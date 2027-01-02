# Installation

These dotfiles are designed to be installed in Arch, or Arch running in WSL2.
paru should be set up before starting.

To install:

```sh
git clone https://github.com/sid-6581/dotfiles ~/.dotfiles
cd ~/.dotfiles
./install
```

# Local PostgreSQL

The PostgreSQL 19 Quadlet is opt-in. It serves localhost on port 5432
and stores the cluster in the Podman volume `postgres19`. To enable it
after installation, make sure port 5432 is free, then run the following.

```sh
ln -s ~/.dotfiles/config-linux/.config/containers/systemd/postgres19.container.bak ~/.config/containers/systemd/postgres19.container
systemctl --user daemon-reload
systemctl --user start postgres19.service
```

A new volume starts empty. To migrate an older cluster, restore a logical
backup with PostgreSQL 19 tools before removing the old volume.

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

## Grok Build

`setup t3` enables [Grok Build](https://t3.codes/docs/providers-grok)
(provider ID `cursor`). Sign in under **Settings → Providers → Grok Build**
on each machine.

`setup t3` copies [the shared instructions](agents/instructions.md) to
`~/.cursor/rules/t3/instructions.mdc` with `alwaysApply: true`. The Cursor SDK
loads this rule in **Full access** threads under your home directory and
skips symlinks to the dotfiles checkout. Rerun `setup t3` after editing the
shared instructions.

The standalone `grok` CLI reads only top-level `.mdc` rules. Keeping the T3
rule in a subfolder lets the CLI load the instructions once through the
`~/.claude/CLAUDE.md` link created by the installer.

## 1Password for local agents

On a trusted KDE desktop, `install-linux` sets up `op-agents` for T3 Code
and native agents. Sign in to the 1Password desktop app and [enable CLI
integration](https://www.1password.dev/cli/app-integration) under **Settings →
Developer**. Approve the request to read the Agents service account token
from Private. KDE may ask you to create or unlock your wallet.

Setup checks that the token lists only **Agents** as readable, then sends
it to `secret-tool` over stdin. It skips WSL and other desktops, and
leaves an existing entry alone even when locked.
Other programs running as your Linux user may also access the unlocked
wallet. The service account can read, edit and delete items in **Agents**.

If sign-in wasn't ready, press `r` and Enter to retry during installation
or run just this step later in Nushell.

```nu
use ~/.dotfiles/nushell/scripts/setup
setup op agents
op-agents vault list
```

After rotating the token and updating **Agents - 1Password service account**
in Private, run `setup op agents --refresh` on each trusted machine.
`op-agents` never falls back to a personal account.

## Council review

In T3 Code, select `$council-review` to have the other two model families
review the current work. The [skill](agents/skills/council-review/SKILL.md)
uses GPT-6.3 Astra (persistent), Claude Opus 5.6 (xhigh) and Gemini 4 Neon
(xhigh), skipping the current model's family. Both reviewers can inspect
the full checkout and run tests. The current model evaluates their findings
and sends fixes back to both reviewers. After three rounds total, it reports
any remaining issues without making further changes.

Codex and Claude enforce manual invocation. [Antigravity](https://antigravity.google/docs/skills/)
can discover skills automatically, so the skill also requires an explicit
user request before starting any reviewers.

`install-linux` links each skill directory in `agents/skills` into
`~/.agents/skills` and `~/.claude/skills`. For Antigravity, it registers
the absolute path of `agents/skills` in [`~/.gemini/config/skills.json`](https://antigravity.google/docs/customization-discovery/?tab=cli)
and removes old dotfiles links from `~/.gemini/config/skills/`. T3 Code
checks those links first, and Antigravity cannot follow them out of its
isolated profile.

To install just the skills, run these commands in Nushell from the checkout
you want to use on each machine.

```nu
use nushell/scripts/setup
setup agent-skills agents/skills
```

Then choose **Restart agent session** in T3 Code's [command palette](https://t3.codes/docs/composer).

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
If you installed from a text console, run `setup t3` from your Wayland desktop.

On KDE Plasma 6.3 or later, `setup t3` reuses T3 Code’s existing
`com.t3tools.T3Code.desktop` entry when the server is enabled. Its MCP
command runs `systemd-run` inline via `sh -c` so concurrent servers have
distinct scopes with the same app ID. If the entry is missing, setup runs
`wayland-mcp` directly and skips pre-authorization. Open T3 Code and run
`setup t3` again once the entry is available.

**T3 Code and its Wayland MCP server share prompt-free screen capture and
input control.** [KDE grants this permission](https://develop.kde.org/docs/administration/portal-permissions/)
to the app ID, which other unsandboxed programs can also claim.

When the server is disabled, setup skips the KDE steps and leaves existing
permissions in place. To restore KDE's prompt for both and keep it on
future runs, set an explicit `no` as your desktop user.

```nu
(
  ^busctl --user call org.freedesktop.impl.portal.PermissionStore
  /org/freedesktop/impl/portal/PermissionStore org.freedesktop.impl.portal.PermissionStore
  SetPermission sbssas kde-authorized true remote-desktop com.t3tools.T3Code 1 no
)
```

The installer uses the latest release if `wayland-mcp` is missing from `PATH`.
On KDE, `setup t3` warns if it finds [v0.6.0](https://github.com/alex-oleshkevich/wayland-mcp/blob/v0.6.0/src/server.rs#L446-L464),
which fails before reaching the capture portal. v0.5.2 works with the same
permission. `setup t3` leaves the installed version unchanged.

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
