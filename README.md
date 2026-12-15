# Installation

These dotfiles are designed to be installed in Arch, or Arch running in WSL2.
paru should be set up before starting.

To install:

```sh
git clone https://github.com/sid-6581/dotfiles ~/.dotfiles
cd ~/.dotfiles
./install
```

# Agent settings

`install-linux` applies the Codex and T3 Code settings. To reapply just those
settings from this checkout, run the following in Nushell.

```nu
use ~/.dotfiles/nushell/scripts/setup
setup codex
setup t3
```

`setup t3` merges the [workflow and model settings](nushell/scripts/setup/files/t3/settings.json)
and [desktop preferences](nushell/scripts/setup/files/t3/client-settings.json)
into `~/.t3/userdata` or `$T3CODE_HOME/userdata`. Edit the two files in this
repo to choose what to sync. Shared lists replace local lists. Other keys,
including project overrides, device access and worktree cleanup, stay local.
Each changed file gets a `.bak` copy of its previous contents. Reopen T3 Code
to pick up desktop preferences if it was running during setup.

## Wayland computer use

`install-linux` installs [`wayland-mcp`](https://github.com/alex-oleshkevich/wayland-mcp)
with `nu-install gh` alongside the other GitHub tools. In a native Linux Wayland
session, `setup t3` uses the executable on `PATH` to configure
[28 tools](nushell/scripts/setup/files/t3/wayland-mcp.json). It preserves
other MCP servers, local environment variables and a disabled server setting.
If you installed from a text console, run `setup t3` from your Wayland desktop.

# ChatGPT Community

Run `setup codex install` in Nushell to clone or update
`~/Code/Personal/codex-desktop-linux` on `main` with `git pull --ff-only`, then
build and install its native package with the features saved in
[`linux-features.json`](nushell/scripts/setup/files/codex/linux-features.json).
Existing per-feature settings are preserved. Builds use a disk-backed cache
for temporary files and eight build threads.

Load the setup module into a Nushell session, then run:

```nu
use ~/.dotfiles/nushell/scripts/setup
setup codex install
```
