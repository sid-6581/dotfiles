# Codex follows symlinks to skill directories but skips symlinked SKILL.md files.
export def main [source: path = ~/.dotfiles/agents/skills] {
  use ../nu-install

  let roots = [
    ($env.HOME | path join .agents skills)
    ($env.HOME | path join .claude skills)
    ($env.HOME | path join .gemini config skills)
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
