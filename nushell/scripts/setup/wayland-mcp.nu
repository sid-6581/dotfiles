use ../log.nu

const version = "v0.6.0"

# Install the pinned release and return its T3 transport on native Wayland.
export def main [] {
  let wsl = $nu.os-info.kernel_version =~ '(?i)microsoft' or ($env.WSL_DISTRO_NAME? | is-not-empty)
  if $nu.os-info.name != "linux" or $wsl {
    return
  }
  if $env.XDG_SESSION_TYPE? != "wayland" and ($env.WAYLAND_DISPLAY? | is-empty) {
    return
  }

  # Archive hashes from the release's SHA256SUMS. The executable hashes let
  # repeat runs verify the installation offline without running an unknown file.
  let release = match $nu.os-info.arch {
    x86_64 => {
      arch: "amd64"
      archive: "268cd19d7b7c48dd49b1d3cd3f10a9358c9301625314791b94a8923dbd00306f"
      binary: "8e8c35aec1e3e7bbd1d99d07a1e18619ca7fbf86ec238a083f53a164bab82dd8"
    }
    aarch64 => {
      arch: "arm64"
      archive: "57774a56e7c531fc5bf004c7a340753768ef4c9a049f9f88f41dc8a7d474636d"
      binary: "a0e70771f8fa1e73ed5af5bc79f06693ad9c6a8a139f697c64dd59905350717f"
    }
    _ => {
      log warning $"No wayland-mcp release for ($nu.os-info.arch)"
      return
    }
  }

  const transport_path = path self files/t3/wayland-mcp.json
  let transport = open $transport_path | update command { path expand --no-symlink }
  let target = $transport.command
  if ($target | path exists --no-symlink) {
    verify $target $release.binary $transport.args
  } else {
    let name = $"wayland-mcp-($version)-linux-($release.arch)"
    let url = $"https://github.com/alex-oleshkevich/wayland-mcp/releases/download/($version)/($name).tar.gz"
    log info $"Installing wayland-mcp ($version) to ($target)"
    let dir = $target | path dirname
    mkdir $dir
    let temp = mktemp --directory --tmpdir-path $dir wayland-mcp.XXXXXX
    try {
      let archive = $temp | path join release.tar.gz
      http get --raw --max-time 2min $url | save --raw $archive
      if (open --raw $archive | hash sha256) != $release.archive {
        error make { msg: $"SHA-256 mismatch for ($name).tar.gz" }
      }
      do --capture-errors { ^tar -xzf $archive -C $temp $"($name)/wayland-mcp" }
      let binary = $temp | path join $name wayland-mcp
      verify $binary $release.binary $transport.args
      mv $binary $target
    } finally {
      rm --recursive --force $temp
    }
  }
  $transport
}

def verify [binary: path, expected: string, args: list<string>] {
  if ($binary | path type) != "file" or (open --raw $binary | hash sha256) != $expected {
    error make { msg: $"Expected wayland-mcp ($version) at ($binary). Refusing to run or replace an unrecognized file." }
  }
  # Check the runtime libraries and tool names without opening the desktop.
  let _ = do --capture-errors { ^$binary ...$args tools --names }
}
