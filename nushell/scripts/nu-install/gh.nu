use log.nu
use state.nu
use utils/extract.nu
use utils/get-executables.nu
use utils/copy-executables.nu

# Downloads a release from GitHub, extracts all binaries, and copies them to
# the target directory. GitHub CLI 2.96.0 or newer can download public
# releases without signing in.
#
# Each repo record should have the following required or optional fields:
#
# check?        An executable to check for. If it was installed any other way, it will not be installed by this function.
#               If it was already installed, it will be removed.
# repo          The repo to download from (OWNER/REPO).
# pattern       The glob pattern to match (must match a single asset).
# tag?          The tag to download, defaults to "Latest".
# process?      Closure to process extracted files in the supplied path and return a list of executables.
# executable?   Treat the downloaded asset as an executable and rename to this argument (overrides process).
export def main [
  repos: list<any>            # The repos to install
  --destination (-d): string  # The destination directory (default $HOME/.local/bin)
] {
  $env.LOG_CATEGORY = "nu-install gh"

  if (which gh | is-empty) {
    log warning "gh not found"
    return
  }

  let destination = $destination | default $"($env.HOME)/.local/bin/" | path expand

  if not ($destination | path exists) {
    log error $"($destination) does not exist"
    return
  }

  for $r in $repos {
    if $r.check? != null {
      let instances = which -a $r.check | get path

      if ($instances | any { ($in | path dirname) != $destination }) {
        uninstall $r.repo
      }

      if ($instances | length) != 0 {
        continue
      }
    }

    # gh release list requires authentication even for public repositories.
    let tag = try {
      match $r.tag? {
        null | "Latest" => {
          http get $"https://api.github.com/repos/($r.repo)/releases/latest" | get tag_name
        }
        $pinned => $pinned
      }
    } catch {|e|
      log error $"Could not get the latest release for ($r.repo). ($e.msg)"
      continue
    }

    # If we've already installed a release with this tag, skip the rest.
    let history_tag = state history get ["gh" $r.repo "tag"]
    if $history_tag == $tag {
      continue
    }

    log info $"Downloading executables from ($r.repo) at ($tag)"

    let temp_directory = mktemp -d

    try {
      ^gh release download -R $r.repo -p $r.pattern -D $temp_directory -- $tag

      let asset_count = ls $temp_directory | length
      if $asset_count != 1 {
        log error $"($asset_count) assets downloaded from ($r.repo), the glob pattern must match a single asset"
        continue
      }

      extract (ls $temp_directory).0.name
      let executables = process $r $temp_directory
      copy-executables $executables $destination

      state history upsert ["gh" $r.repo] {
        tag: $tag
        executables: ($executables | each { path basename })
      }
    } catch {|e|
      log error $"Error downloading assets from ($r.repo): ($e.msg)"
    }

    rm -rf $temp_directory
  }
}

# Deletes executables installed from GitHub.
export def uninstall [
  repo: string                    # The repo to download for (OWNER/REPO)
  --destination (-d): string      # The destination directory (default $HOME/.local/bin)
] {
  $env.LOG_CATEGORY = "nu-install gh uninstall"

  let destination = $destination | default ($env.HOME | path join .local bin)
  let executables = state history get ["gh" $repo "executables"]

  if ($executables | is-empty) {
    return
  }

  log info $"Deleting executables downloaded from repo ($repo)"

  $executables | each { rm -f ([$destination $in] | path join) }

  state history remove ["gh" $repo]
}

# Process extracted files in temp directory and return a list of the executables to keep.
def process [
  repo: any
  path: string
]: nothing -> list<string> {
  if $repo.executable? != null {
    let original = (ls $path).name.0
    let new = [$path $repo.executable] | path join
    mv $original $new

    if $nu.os-info.name == "linux" {
      ^chmod +x $new
    }

    return [$new]
  }

  if $repo.process? != null {
    return (do $repo.process $path)
  }

  get-executables $path
}
