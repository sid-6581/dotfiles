use ../log.nu

const app_id = "com.t3tools.T3Code"

# Apply the shared T3 Code preferences while keeping machine-specific settings.
export def main [] {
  $env.LOG_CATEGORY = "setup t3"
  const defaults_dir = path self files/t3
  let home = $env.T3CODE_HOME? | default --empty ($nu.home-dir | path join .t3)
  let state_dir = $home | path join userdata | path expand

  let wsl = $nu.os-info.kernel_version =~ '(?i)microsoft' or ($env.WSL_DISTRO_NAME? | is-not-empty)
  let wayland = $env.XDG_SESSION_TYPE? == "wayland" or ($env.WAYLAND_DISPLAY? | is-not-empty)
  let kde = ($env.XDG_CURRENT_DESKTOP? | default "") =~ '(?i)(^|:)kde(:|$)'
  let servers = [
    browse
    (if $nu.os-info.name == "linux" and $wayland and not $wsl { "wayland-mcp" })
  ] | compact

  # Validate both files before writing anything or granting desktop access.
  let files = [settings.json client-settings.json] | each {|name|
    let path = $state_dir | path join $name | path expand
    let config: record = if ($path | path exists) { open --raw $path | from json --strict } else { {} }
    let defaults = open ($defaults_dir | path join $name)
    # Replace managed lists (favorites, hidden models and model options) as units.
    mut updated = $config | merge deep --strategy overwrite $defaults
    mut kde_wayland = false
    if $name == "settings.json" {
      for server in $servers {
        let transport = open ($defaults_dir | path join $"($server).json")
        let command = which $transport.command | get -o 0.path
        if $command == null { continue }

        let key = [mcpServers $server] | into cell-path
        let local = $config | get -o $key
        let enabled = $local.enabled? | default true
        if $server == "wayland-mcp" and $enabled and $kde { $kde_wayland = true }

        # Only add shared variables that aren't already set locally.
        let local_env = $local.transport?.env? | default []
        let missing_env = $transport.env? | default []
          | where name not-in ($local_env | get name)
        let server_env = $local_env | append $missing_env
        $updated = $updated | upsert $key {
          enabled: $enabled
          transport: ($transport | update command $command | upsert env $server_env)
        }
      }
    }
    { path: $path, config: $config, updated: $updated, kde_wayland: $kde_wayland }
  }

  mut authorize = false
  for file in $files {
    mut updated = $file.updated
    if $file.kde_wayland {
      try {
        let transport = $updated.mcpServers.wayland-mcp.transport
        $updated.mcpServers.wayland-mcp.transport = kde-wayland-transport $transport
        $authorize = true
      } catch {|err|
        log warning $"Using wayland-mcp directly because KDE setup failed. ($err.msg)"
      }
    }
    if $updated == $file.config {
      log info $"($file.path) is already up to date"
    } else {
      write-config $file.path ($updated | to json --indent 2)
    }
  }
  if $authorize {
    try {
      authorize-kde-wayland
    } catch {|err|
      log warning $"KDE may prompt for screen capture and input. ($err.msg)"
    }
  }
}

# Use the same app ID as T3 Code.
def kde-wayland-transport [transport: record] {
  let systemd_run = which ^systemd-run | get -o 0.path
  if $systemd_run == null { error make { msg: "systemd-run not found" } }

  # sh expands $$ for concurrent scopes. Pass systemd-run as $0 and all other arguments verbatim.
  let shell = which ^sh | get 0.path
  let args = [
    -c $'exec "$0" --unit=app-($app_id)-$$.scope "$@"' $systemd_run
    --user --scope --quiet --collect --slice-inherit --expand-environment=no
    -- $transport.command
  ]

  # Verify the user manager can start a scope before granting access.
  let version = do --capture-errors { ^$shell ...$args --version } | str trim
  if $version == "wayland-mcp 0.6.0" {
    log warning "wayland-mcp 0.6.0 fails before reaching KDE's capture portal. Version 0.5.2 works."
  }

  # Check that GIO can load the matching desktop entry without launching T3 Code.
  if (do { ^gapplication list-actions $app_id } | complete).exit_code != 0 {
    error make { msg: $"Cannot find ($app_id).desktop. Open T3 Code and rerun setup t3." }
  }

  $transport | update command $shell | update args ($args | append $transport.args)
}

# The permission is shared with T3 Code. Respect any existing local choice.
def authorize-kde-wayland [] {
  let store = [
    --user call org.freedesktop.impl.portal.PermissionStore
    /org/freedesktop/impl/portal/PermissionStore org.freedesktop.impl.portal.PermissionStore
  ]
  # GetPermission fails if the resource doesn't exist yet.
  let ids = ^busctl --json=short ...$store List s kde-authorized | from json | get data.0
  if "remote-desktop" in $ids {
    let current = ^busctl --json=short ...$store GetPermission sss kde-authorized remote-desktop $app_id
      | from json | get data.0
    if ($current | is-not-empty) {
      if "yes" not-in $current { log info $"Keeping the existing KDE permission for ($app_id)" }
      return
    }
  }
  log info $"Pre-authorizing KDE screen capture and input for ($app_id)"
  do --capture-errors {
    ^busctl ...$store SetPermission sbssas kde-authorized true remote-desktop $app_id 1 yes
  }
}

def write-config [path: path, contents: string] {
  let exists = $path | path exists
  let dir = $path | path dirname
  if not ($dir | path exists) {
    mkdir $dir
    if $nu.os-info.name == "linux" { ^chmod 700 $dir }
  }
  let temp = mktemp --tmpdir-path $dir t3-settings.XXXXXX
  try {
    if $exists {
      cp --preserve [mode] $path $temp
    }
    $contents | save --raw --force $temp

    if $exists {
      let backup = $"($path).bak"
      if ($backup | path type) not-in [null file] {
        error make { msg: $"Cannot back up ($path) because ($backup) is not a regular file" }
      }
      log info $"Backing up ($path) to ($backup)"
      cp --force --preserve [mode] $path $backup
    }
    log info $"Writing ($path)"
    mv --force $temp $path
  } catch {|err|
    rm --force $temp
    error make $err
  }
}
