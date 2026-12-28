---
description: Environment init and install application.
icon: bullseye-arrow
---

# Environment

[![make-test](https://github.com/logic3579/environment/actions/workflows/make-test.yml/badge.svg)](https://github.com/logic3579/environment/actions/workflows/make-test.yml)

Personal dotfiles, Homebrew packages, application configs, and utility scripts. A one-time `scripts/init.sh` prepares a fresh machine (macOS / Debian / Fedora); the `Makefile` then installs packages and links configs, unattended and safe to re-run.

## Quick Start

### New machine

1. Get `git`:
   - macOS: `xcode-select --install` (Command Line Tools also provide `make`)
   - Debian / Ubuntu: `sudo apt install -y git` · Fedora: `sudo dnf install -y git`
2. Clone this repository and run the one-time init as a regular user with sudo:

```bash
git clone https://github.com/logic3579/environment.git ~/Projects/environment
cd ~/Projects/environment
scripts/init.sh --all   # one command: prepare, then make all + make zsh
# or: scripts/init.sh   # prepare only, then follow its printed next steps
```

`init.sh` installs system prerequisites (Linux: build tools, `make`, `git`, `fontconfig`, `zsh`), installs Homebrew, then asks everything up front: Git identity, on macOS the Homebrew environment (`macos` / `macos-work`), and whether to make zsh the login shell. Re-running it skips what is done. Without `--all`, run the printed next steps yourself:

```bash
eval "$(<brew path> shellenv)"   # put brew on PATH in this shell (printed by init.sh)
make all                          # Homebrew packages + dotfiles, unattended
make zsh                          # shell framework
```

### Day to day

Running `make` without a target displays help. `make all` re-syncs packages and links; it never prompts once `init.sh` has run.

```bash
make all

# Pick your shell framework
make zsh        # oh-my-zsh + plugins, link ~/.zshrc (login shell is offered by init.sh)
make bash       # oh-my-bash (unattended), link ~/.bashrc
```

> The Homebrew environment is chosen once per machine: on macOS the first `brew_install` / `brew_dump` asks `macos` (default) or `macos-work` and saves it to `.brew-env` (git-ignored); Linux / WSL always uses `linux-common`. Override with `BREW_ENV=…` or `BREWFILE=…`. See [Homebrew environments](homebrew/README.md).

All environments install JetBrains Mono Nerd Font through Homebrew; Linux also
refreshes the font cache after installation. Terminal configs use
`JetBrainsMono Nerd Font Mono`. For SSH, install and select the font on the client
machine; for a Windows-hosted WSL terminal, do so on Windows.

## Makefile Targets

Run `make help` for the live list. Current targets:

| Target                | Description                                                                |
| --------------------- | -------------------------------------------------------------------------- |
| `all`                 | `test` → `brew_install` → `dot_config` → `clean` (run `scripts/init.sh` once first) |
| `brew_install`        | Install packages via `brew bundle` (Brewfile-macos on macOS, Brewfile-linux-common on Linux) |
| `brew_dump`           | Export installed packages to the selected Brewfile (overwrite)             |
| `dot_config`          | Symlink editor / git ignore / terminal / multiplexer / coding-agent configs; install editor plugins |
| `bash`                | Install oh-my-bash, link `~/.bashrc`                                       |
| `zsh`                 | Install oh-my-zsh + Powerlevel10k + plugins, link `~/.zshrc` and `~/.p10k.zsh` |
| `clean`               | Remove broken symlinks under `~/.config`                                   |
| `test`                | Print resolved Makefile variables                                          |

## Project Layout

```
.
├── Makefile                # Entry point — run `make help` for targets
├── homebrew/               # Homebrew package manifests
│   ├── Brewfile-macos           # Default environment (macOS)
│   ├── Brewfile-macos-work      # Work environment — DevOps tooling (macOS)
│   └── Brewfile-linux-common    # Linux / WSL environment snapshot
├── dotfiles/               # Symlinked to ~/.config/ or $HOME
│   ├── git/                # Global gitignore → ~/.config/git/ignore (identity is prompted, not stored)
│   ├── tmux/               # tmux.conf — prefix C-z, catppuccin macchiato
│   ├── herdr/              # herdr agent multiplexer — config.toml, tmux-style keys
│   ├── nvim/               # Neovim — lazy.nvim, LSP, Tree-sitter, Snacks
│   │   ├── init.lua        # Entry point — native require
│   │   └── lua/
│   │       ├── core/       # Options, keymaps, autocmds, completion, LSP, lazy.nvim
│   │       └── plugins/    # Plugin specs grouped by editing, navigation and UI
│   ├── vim/                # Vim — Vundle, fallback editor
│   ├── alacritty/          # Alacritty terminal
│   ├── wezterm/            # WezTerm terminal
│   ├── ghostty/            # Ghostty terminal
│   ├── zshrc               # Zsh — oh-my-zsh + autosuggestions + syntax-highlighting
│   ├── bashrc              # Bash — oh-my-bash, cross-platform (macOS + Linux)
│   ├── claude/             # Claude Code — settings.json
│   ├── codex/              # Codex CLI — config.toml, env.example
│   ├── opencode/           # OpenCode — opencode.json
│   ├── pi/                 # Pi agent — settings.json
│   └── pgpass              # libpq password template (manual install)
├── appfiles/               # Manual app-config backups (not symlinked)
├── scripts/                # Utility scripts (shell / python / go)
└── .github/workflows/      # CI — make test + ShellCheck
```

## Neovim

Requires Neovim 0.12+. Neovim and lualine use Solarized Dark. Under
`dotfiles/nvim/lua/`, `core/` holds native settings, LSP, completion and the
lazy.nvim bootstrap. Plugin specs are grouped by function.

| Module | Responsibilities |
| --- | --- |
| `plugins/editor.lua` | Tree-sitter (including JavaScript, TypeScript and TSX), text objects, surround, pairs and Conform formatting |
| `plugins/nav.lua` | Snacks Picker and Explorer, reference jumps, file rename, document symbols and sessions |
| `plugins/ui.lua` | Solarized, lualine, Snacks UI, Markdown rendering and key hints |

The leader key is Space. Use `<leader>ff` to find files (including dotfiles),
`<leader>fg` to grep the project, `<leader>f/` to search lines in the current
buffer, `<leader>fb` for buffers and `<leader>fh` for help. Use `<leader>e` to
toggle Explorer, `<leader>sw` to save a session and `<leader>ss` to find one.
Use `<leader>o` for the native Markdown table of contents or the Snacks symbol
picker (LSP with a Tree-sitter fallback).
All three Brewfiles include `fd` for Explorer searches and `ripgrep` for grep.

`init.lua` loads `core/lsp.lua` and `core/completion.lua` directly. All three
Brewfiles include the six language servers. To install them directly, run

```bash
brew install bash-language-server lua-language-server python-lsp-server gopls typescript yaml-language-server
```

Open a Bash, Lua, Python, Go, TypeScript/JavaScript or YAML file. Use
`:checkhealth vim.lsp` to check attachment and `:lsp restart` to restart servers.
YAML uses SchemaStore for schema associations and Prettier for formatting.
Completion appears automatically. Ctrl-Space opens the menu, Tab / Shift-Tab
select candidates or jump snippet placeholders, Enter / Ctrl-Y accept, and
Ctrl-E dismisses. LuaLS uses bundled Neovim types unless the project has its own
`.luarc.json` or `.luarc.jsonc`.

TypeScript requires version 7+ and uses its own `tsc --lsp --stdio` server.
Ensure PATH resolves `tsc` to that version; the older `typescript-language-server`
wrapper requires TypeScript <= 6 and is not used here.

Conform uses external formatters from PATH on save and via `<leader>cf`.
All three Brewfiles include `stylua`, `shfmt`, `ruff`, `taplo`, and `prettier`.
Go provides `gofmt`. `:ConformInfo` shows availability.
Installed linters require an LSP
integration or a separate runner to publish diagnostics; BashLS uses ShellCheck.
After removing Mason, restart the terminal so its old PATH entry is dropped.

## PostgreSQL Credentials

`dotfiles/pgpass` is a manual template for the libpq password file. Not symlinked by `make` — install by hand when needed:

```bash
cp dotfiles/pgpass ~/.pgpass
chmod 600 ~/.pgpass   # libpq requires owner-only permissions
```

Format per line: `hostname:port:database:username:password` (use `*` as a wildcard).

## Application Config Backups

Files under `appfiles/` are manual backups — restore by importing or copying them into the respective app:

| File                                    | App                          |
| --------------------------------------- | ---------------------------- |
| `appfiles/autokey.ahk`                  | AutoHotkey v2 (Windows only) |
| `appfiles/follow.opml`                  | Folo / RSS reader            |
| `appfiles/Preferences.sublime-settings` | Sublime Text                 |
| `appfiles/vscode.settings.json`         | Visual Studio Code           |
| `appfiles/ZeroOmegaOptions.json`        | SwitchyOmega / ZeroOmega     |

## Scripts

| Script                         | Purpose                            |
| ------------------------------ | ---------------------------------- |
| `scripts/decorate-requests.py` | Incomplete requests API-wrapper example           |
| `scripts/brew-env.sh`          | Resolve / save the Homebrew environment (`-f` to re-select) |
| `scripts/generate-secret.sh`   | Random password + SHA256 / JWT secret |
| `scripts/getcdn-realip.go`     | Snapshot Cloudflare/CloudFront IP ranges       |
| `scripts/git-identity.sh`      | Prompt for Git user.name / user.email (`-f` to re-enter) |
| `scripts/helm-middleware.sh`   | Helm middleware utility            |
| `scripts/init.sh`              | One-time machine init: system prerequisites, Homebrew, Git identity, Brewfile choice |
| `scripts/link.sh`              | Idempotent symlink; backs up existing real files / dirs |
| `scripts/login-shell.sh`       | Offer to switch the login shell (default zsh) via chsh |
| `scripts/trash.sh`             | Safe delete — move to system Trash |

## Project Conventions

[AGENTS.md](AGENTS.md) is the sole project convention file for AI agents, covering cross-platform bootstrap rules, config maintenance, and verification.

## References

1. [Homebrew](https://brew.sh) · [USTC Mirror](https://mirrors.ustc.edu.cn/help/brew.git.html)
2. [oh-my-zsh](https://github.com/ohmyzsh/ohmyzsh) · [oh-my-bash](https://github.com/ohmybash/oh-my-bash)
3. [Vim Awesome](https://vimawesome.com/) · [Awesome Neovim](https://github.com/rockerBOO/awesome-neovim)
4. [Nerd Fonts](https://www.nerdfonts.com/)
