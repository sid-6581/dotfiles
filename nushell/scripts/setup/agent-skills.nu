use ../log.nu
use ../nu-install
use write-config.nu

export def main [source: path = ~/.dotfiles/agents/skills] {
  $env.LOG_CATEGORY = "setup agent-skills"
  let resolved = $source | path expand --strict
  if ($resolved | path type) != "dir" {
    error make { msg: $"Expected a directory at ($resolved)" }
  }
  let config = $env.HOME | path join .gemini config
  register-skills ($config | path join skills.json) $resolved
  remove-old-links ($config | path join skills) $resolved

  # Codex follows symlinks to skill directories but skips symlinked SKILL.md files.
  let roots = [
    ($env.HOME | path join .agents skills)
    ($env.HOME | path join .claude skills)
  ]

  for skill in (ls $source | where type == dir) {
    if ($skill.name | path join SKILL.md | path type) != "file" { continue }
    let name = $skill.name | path basename
    let links = $roots | each {|root|
      { target: $skill.name, link: ($root | path join $name) }
    }
    nu-install link --directory $links
  }
}

# T3 resolves relative paths inside the isolated profile and doesn't expand ~.
def register-skills [path: path, source: path] {
  let path = if ($path | path exists --no-symlink) { $path | path expand --strict } else { $path }
  let config: record = if ($path | path exists) { open --raw $path | from json --strict } else { {} }
  let entries: list<record<path: string>> = $config.entries? | default []
  let previous = nu-install state history get [agent-skills gemini]

  # When switching checkouts, replace only the unmodified entry we installed.
  let retained = $entries | where {|entry| $previous == $source or $entry != { path: $previous } }
  let registered = $source in ($retained | get path)
  let updated = if $registered { $retained } else { $retained | append { path: $source } }
  if $updated == $entries { return }

  write-config $path ($config | upsert entries $updated | to json --indent 2)
  if $registered {
    nu-install state history remove [agent-skills gemini]
  } else {
    nu-install state history upsert [agent-skills gemini] $source
  }
}

# Directory scans take precedence over the manifest. Remove links only after it is ready.
def remove-old-links [directory: path, source: path] {
  if ($directory | path type) != "dir" { return }

  let roots = [$source ($env.HOME | path join .dotfiles agents skills | path expand)]
  for link in (ls -al $directory | where type == symlink) {
    let target = $directory | path join $link.target | path expand
    let installed = nu-install state history get [link $link.name target]
    let from_dotfiles = $roots | any {|root| $target | str starts-with $"($root)/" }
    let previous_checkout = $link.target == $installed and (
      $target | str ends-with $"/agents/skills/($link.name | path basename)"
    )
    if not $from_dotfiles and not $previous_checkout { continue }

    log info $"Removing old skill link at ($link.name)"
    rm $link.name
    if $installed != null {
      nu-install state history remove [link $link.name]
    }
  }
}
