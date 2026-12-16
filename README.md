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

`setup t3` sets **Full access** as the default for new threads. Agents can
run commands without asking for approval. Existing threads and project
overrides keep their saved permissions.

`setup t3` merges the [workflow and model settings](nushell/scripts/setup/files/t3/settings.json)
and [desktop preferences](nushell/scripts/setup/files/t3/client-settings.json)
into `~/.t3/userdata` or `$T3CODE_HOME/userdata`. Edit the two files in this
repo to choose what to sync. Shared lists replace local lists. Other keys,
including project overrides, device access and worktree cleanup, stay local.
Each changed file gets a `.bak` copy of its previous contents. Reopen T3 Code
to pick up desktop preferences if it was running during setup.

For each MCP server below, `setup t3` resolves the executable on `PATH`,
preserves local environment variables and keeps disabled servers disabled.
It skips missing executables and leaves other servers alone.

## OpenCode Browse

If `browse` is missing from `PATH`, `install-linux` installs [OpenCode Browse](https://github.com/anomalyco/browse)
with `nu-install paru` using the `opencode-browse-bin` package. `setup t3`
configures the [Browse MCP server](nushell/scripts/setup/files/t3/browse.json)
to run `browse mcp --tools plain`.

On each new Vivaldi profile, install the [OpenCode Browse extension](https://chromewebstore.google.com/detail/mfnicocicmmlkpjnaffgihfjhdgjkdjg).
Run `browse pair` and enter the one-time code on the extension's setup page.
Run `browse status` to check the connection. Pairing stays local to the machine.

## Wayland computer use

`install-linux` installs [`wayland-mcp`](https://github.com/alex-oleshkevich/wayland-mcp)
with `nu-install gh` alongside the other GitHub tools. In a native Linux Wayland
session, `setup t3` configures [28 tools](nushell/scripts/setup/files/t3/wayland-mcp.json).
T3 passes `WAYLAND_DISPLAY` and `XDG_RUNTIME_DIR` from the current session to
the server so Codex can find the desktop. Local overrides take precedence.
On KDE, approve the screen sharing prompt when you first use capture or input.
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
