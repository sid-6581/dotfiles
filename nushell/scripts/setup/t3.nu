# Apply the shared T3 Code preferences while keeping machine-specific settings.
export def main [] {
  use ../log.nu
  $env.LOG_CATEGORY = "setup t3"

  const defaults_dir = path self files/t3
  let home = $env.T3CODE_HOME? | default --empty ($nu.home-dir | path join .t3)
  let state_dir = $home | path join userdata | path expand

  let wsl = $nu.os-info.kernel_version =~ '(?i)microsoft' or ($env.WSL_DISTRO_NAME? | is-not-empty)
  let wayland = $env.XDG_SESSION_TYPE? == "wayland" or ($env.WAYLAND_DISPLAY? | is-not-empty)
  let transport = if $nu.os-info.name == "linux" and $wayland and not $wsl {
    let server = open ($defaults_dir | path join wayland-mcp.json)
    let command = which $server.command | get -o 0.path
    if $command != null {
      $server | update command $command
    }
  }

  # Read both files before updating either, so invalid JSON stops the setup.
  let changes = [settings.json client-settings.json] | each {|name|
    let path = $state_dir | path join $name | path expand
    let exists = $path | path exists
    let config = if $exists { open --raw $path | from json --strict } else { {} }
    let defaults = open ($defaults_dir | path join $name)
    # Replace managed lists (favorites, hidden models and model options) as units.
    let updated = $config | merge deep --strategy overwrite $defaults
    let updated = if $name == "settings.json" and $transport != null {
      # Keep local environment variables and an explicit opt-out.
      let server = $config.mcpServers?.wayland-mcp?
      $updated | upsert mcpServers.wayland-mcp {
        enabled: ($server.enabled? | default true)
        transport: ($transport | upsert env ($server.transport?.env? | default []))
      }
    } else {
      $updated
    }

    if $updated == $config {
      log info $"($path) is already up to date"
    } else {
      { path: $path, exists: $exists, contents: ($updated | to json --indent 2) }
    }
  }

  for change in $changes {
    let path = $change.path
    let dir = $path | path dirname
    if not ($dir | path exists) {
      mkdir $dir
      if $nu.os-info.name == "linux" {
        ^chmod 700 $dir
      }
    }
    let temp = mktemp --tmpdir-path $dir t3-settings.XXXXXX
    try {
      if $change.exists {
        cp --preserve [mode] $path $temp
      }
      $change.contents | save --raw --force $temp

      if $change.exists {
        log info $"Backing up ($path) to ($path).bak"
        cp --force --preserve [mode] $path $"($path).bak"
      }
      log info $"Writing ($path)"
      mv --force $temp $path
    } catch {|err|
      rm --force $temp
      error make $err
    }
  }
}
