use ../log.nu

# Back up the original and replace the configuration atomically.
export def main [path: path, contents: string] {
  let exists = $path | path exists
  let dir = $path | path dirname
  if not ($dir | path exists) {
    mkdir $dir
    if $nu.os-info.name == "linux" { ^chmod 700 $dir }
  }
  let temp = mktemp --tmpdir-path $dir settings.XXXXXX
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
