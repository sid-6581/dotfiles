# Apply the shared T3 Code preferences while keeping machine-specific settings.
export def main [] {
  use ../log.nu
  use wayland-mcp.nu
  $env.LOG_CATEGORY = "setup t3"

  const defaults_dir = path self files/t3
  let home = $env.T3CODE_HOME? | default --empty ($nu.home-dir | path join .t3)
  let state_dir = $home | path join userdata | path expand

  # Read both files before updating either, so invalid JSON stops the setup.
  let files = [settings.json client-settings.json] | each {|name|
    let path = $state_dir | path join $name | path expand
    let exists = $path | path exists
    let config = if $exists { open --raw $path | from json --strict } else { {} }
    { name: $name, path: $path, exists: $exists, config: $config }
  }

  let transport = wayland-mcp
  let changes = $files | each {|file|
    let defaults = open ($defaults_dir | path join $file.name)
    # Replace managed lists (favorites, hidden models and model options) as units.
    let updated = $file.config | merge deep --strategy overwrite $defaults
    let updated = if $file.name == "settings.json" and $transport != null {
      # Keep local environment variables and an explicit opt-out.
      let server = $file.config.mcpServers?.wayland-mcp?
      $updated | upsert mcpServers.wayland-mcp {
        enabled: ($server.enabled? | default true)
        transport: ($transport | upsert env ($server.transport?.env? | default []))
      }
    } else {
      $updated
    }

    if $updated == $file.config {
      log info $"($file.path) is already up to date"
    } else {
      { path: $file.path, exists: $file.exists, contents: ($updated | to json --indent 2) }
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
