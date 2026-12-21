use ../log.nu

# Sets up onepassword files.
export def main [] {
  const new_custom_allowed_browsers_path = path self files/1password/custom_allowed_browsers
  ^sudo mkdir -p /etc/1password
  ^sudo cp $new_custom_allowed_browsers_path /etc/1password/custom_allowed_browsers

  mkdir ($env.HOME)/.config/rclone
  ^op --account my.1password.com read "op://Private/rclone.conf/notesPlain" | save -f ($env.HOME)/.config/rclone/rclone.conf
  ^op --account my.1password.com read "op://Private/.env/notesPlain" | save -f ($env.HOME)/.env
  ^op --account my.1password.com read "op://Private/github-sid-6581/Security/url" | save -f ($env.HOME)/.git-credentials
}

const agents_attributes = [application op-agents vault Agents type 1password-service-account]

# Address KDE directly so D-Bus can start it on a fresh desktop. SearchItems
# returns both unlocked and locked paths without retrieving any secrets.
def agents-wallet [] {
  const kde_service = "org.kde.secretservicecompat"
  let items = do --capture-errors {
    (
      ^/usr/bin/busctl --user --json=short --timeout=5s call $kde_service /org/freedesktop/secrets
        org.freedesktop.Secret.Service SearchItems "a{ss}" 3 ...$agents_attributes
    )
  } | from json
  if $items.type != "aoao" or ($items.data | length) != 2 { return null }
  let names = do --capture-errors { ^/usr/bin/busctl --user --json=short list } | from json
  let owner = $names | where name == "org.freedesktop.secrets" | get 0.connection
  if ($owner | is-empty) or ($names | where connection == $owner and name == $kde_service | is-empty) {
    return null
  }
  { owner: $owner, exists: ($items.data | flatten | is-not-empty) }
}

# Check the candidate before it can replace a working entry. Scope the token
# to this CLI call and keep both output streams out of the installer log.
def agents-only []: string -> bool {
  $env.OP_BIOMETRIC_UNLOCK_ENABLED = "false"
  $env.OP_SERVICE_ACCOUNT_TOKEN = $in
  let result = ^/usr/bin/op vault list --format=json | complete
  if $result.exit_code != 0 { return false }
  try { ($result.stdout | from json | get name) == ["Agents"] } catch { false }
}

# Bootstrap op-agents once per KDE desktop, independently of the other Private files.
export def agents [
  --refresh # Replace the existing entry after rotating the token in Private
] {
  $env.LOG_CATEGORY = "setup op agents"
  let wsl = $nu.os-info.kernel_version =~ '(?i)microsoft' or ($env.WSL_DISTRO_NAME? | is-not-empty)
  let kde = ($env.XDG_CURRENT_DESKTOP? | default "") =~ '(?i)(^|:)kde(:|$)'
  if $nu.os-info.name != "linux" or $wsl or not $kde { return }

  # Ignore inherited service accounts, sessions, Connect settings and debug flags.
  hide-env --ignore-errors ...($env | columns | where { str starts-with "OP_" })
  let retry = if $refresh { "setup op agents --refresh" } else { "setup op agents" }
  let wallet = try { agents-wallet } catch { null }
  if $wallet == null {
    log warning $"KDE Wallet must provide the Secret Service. Once it is available, run ($retry)."
    return
  }
  if $wallet.exists and not $refresh {
    log info "KDE Wallet already has the Agents credential"
    return
  }
  if not ("/usr/bin/op" | path exists) or not ("/usr/bin/secret-tool" | path exists) {
    log warning $"Install 1password-cli and libsecret, then run ($retry)."
    return
  }

  $env.OP_BIOMETRIC_UNLOCK_ENABLED = "true"
  const reference = "op://Private/Agents - 1Password service account/credential"
  log info "Approve the 1Password request to set up op-agents in KDE Wallet"
  mut result = ^/usr/bin/op --account my.1password.com read --no-newline $reference | complete
  if $result.exit_code != 0 and (is-terminal --stdin) {
    log warning "Sign in to the 1Password app and enable Settings → Developer → Integrate with 1Password CLI."
    if (input "Press r then Enter to retry, or Enter to skip: ") == "r" {
      $result = (^/usr/bin/op --account my.1password.com read --no-newline $reference | complete)
    }
  }
  if $result.exit_code != 0 or ($result.stdout | describe) != "string" or $result.stdout !~ '\Aops_[!-~]+\z' {
    log warning $"Could not read a valid Agents token from Private. Check the app and run ($retry) again."
    return
  }
  if not ($result.stdout | agents-only) {
    log warning $"Could not verify that the token can read only the Agents vault. Check access and run ($retry) again."
    return
  }

  # Send only to the same KDE Wallet process and only via stdin. Suppress tool diagnostics.
  $env.SECRET_BACKEND = "service"
  $env.SECRET_SERVICE_BUS_NAME = $wallet.owner
  let stored = $result.stdout
    | ^/usr/bin/secret-tool store "--label=1Password - Agents service account" ...$agents_attributes
    | complete
  if $stored.exit_code != 0 {
    log warning $"Could not save the Agents credential. Unlock KDE Wallet and run ($retry) again."
    return
  }
  log info "Saved the Agents credential in KDE Wallet"
}
