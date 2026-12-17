# AGENTS.md

Personal dotfiles, Homebrew packages, app configs, and utility scripts.
Not a software project — a machine bootstrap repo: one-time `scripts/init.sh`, then a single `Makefile`.

This is the sole project convention file for all AI agents. Maintain project-specific agent instructions here.

## What agents must know

- **Cross-platform**: macOS (daily driver, Apple Silicon, `/opt/homebrew`) and Linux (Debian/Fedora). Shell configs (`zshrc`, `bashrc`) probe Homebrew paths — never hardcode `/opt/homebrew`.
- **CI**: `make test` + ShellCheck on `scripts/*.sh`. Runs on Ubuntu on push to `main` only (`.github/workflows/make-test.yml`), with no PR trigger. `make test` only prints variables; it does not exercise scripts or configs.
- **Commits**: [Conventional Commits](https://www.conventionalcommits.org/) — `type(scope): description`. Common types: `chore`, `fix`, `style`, `feat`. Common scopes: `tmux`, `nvim`, `brew`, `zsh`, `shell`, `opencode`.

## Commands

```bash
scripts/init.sh # one-time, interactive: system prerequisites, Homebrew, Git identity, Brewfile choice, login shell (re-runnable; --all also runs make all + make zsh)
make            # default: display help
make all        # test → brew_install → dot_config → clean (packages + editor/git/terminal/agent configs; unattended)
make test       # print resolved Makefile variables (also CI verification)
make brew_install # brew bundle (requires brew from init.sh; env from .brew-env, prompted once on macOS if init.sh did not save it; override: BREW_ENV=… / BREWFILE=path)
make brew_dump  # overwrite selected environment snapshot; Linux/WSL adds --no-winget
make zsh        # oh-my-zsh (--unattended, re-installed if ~/.oh-my-zsh lacks oh-my-zsh.sh) + Powerlevel10k + plugins + symlink ~/.zshrc ~/.p10k.zsh; prints a chsh hint if zsh is not the login shell
make bash       # oh-my-bash (--unattended, re-installed if ~/.oh-my-bash lacks oh-my-bash.sh) + symlink ~/.bashrc
make dot_config # symlink editor/git ignore/terminal/multiplexer/coding-agent configs + editor plugins
make help       # list targets with ## descriptions
make clean      # remove broken symlinks in ~/.config
```

Fresh machine: get `git` (macOS `xcode-select --install`; Linux `apt`/`dnf install git`), clone, run `scripts/init.sh --all` (or `scripts/init.sh`, then `make all` and `make zsh`). `make all` does not run the shell targets (`bash` / `zsh`); invoke them separately. Avoid `make -j all`: its prerequisites are not dependency-chained. Use `make -n <target>` to preview machine-changing commands.

## Architecture

```
.
├── Makefile                 # Main entry: install, link, clean
├── homebrew/
│   ├── Brewfile-macos           # Homebrew packages (default, macOS)
│   ├── Brewfile-macos-work      # Homebrew packages (Work environment, macOS)
│   └── Brewfile-linux-common    # Full Linux/WSL Homebrew bundle
├── dotfiles/
│   ├── git/ignore           # Global gitignore → ~/.config/git/ignore
│   ├── tmux/tmux.conf       # tmux config (prefix: C-z)
│   ├── herdr/config.toml    # herdr agent multiplexer config (prefix: ctrl+z)
│   ├── nvim/                # Neovim config (lazy.nvim plugin manager)
│   │   ├── init.lua         # Entry: loads core/* and bootstraps lazy.nvim
│   │   └── lua/
│   │       ├── core/        # Core config (option, keymap, autocmd, completion, lazynvim)
│   │       └── plugins/     # Plugin specs (lazy.nvim format) and native LSP config
│   ├── vim/vimrc            # Vim config (Vundle)
│   ├── wezterm/wezterm.lua  # WezTerm terminal config (cross-platform: macOS + Windows)
│   ├── alacritty/alacritty.toml # Alacritty terminal config (cross-platform: macOS + Windows)
│   ├── ghostty/config       # Ghostty terminal config
│   ├── claude/              # Claude Code config
│   │   ├── settings.json
│   │   └── env.example      # Provider/model environment template
│   ├── codex/               # Codex CLI config
│   │   ├── config.toml
│   │   └── env.example      # Manual provider environment examples
│   ├── opencode/            # OpenCode CLI config
│   │   └── opencode.json
│   ├── zshrc/               # Zsh config: zshrc + p10k.zsh (oh-my-zsh + Powerlevel10k)
│   ├── bashrc/              # Bash config: bashrc (oh-my-bash, cross-platform: macOS + Linux)
│   ├── pi/                 # settings.json
│   └── pgpass               # libpq password template (manual install — see README)
├── appfiles/                # Application config backups (manual; may include platform-specific files)
├── scripts/
│   ├── trash.sh             # Safe delete (move to system trash)
│   ├── brew-env.sh          # Resolve/save the per-machine Homebrew environment (.brew-env)
│   ├── generate-secret.sh   # Random password + SHA256 / JWT HMAC secret generator
│   ├── git-identity.sh      # Prompt for per-machine Git user.name / user.email
│   ├── herdr-layout.sh      # Recreate herdr workspaces/tabs on a running server
│   ├── init.sh              # One-time interactive machine init (prerequisites, Homebrew, Git identity, Brewfile)
│   ├── link.sh              # Idempotent symlink: skip correct links, back up real files/dirs
│   ├── login-shell.sh       # Offer to chsh to zsh (or another /etc/shells entry)
│   ├── helm-middleware.sh   # Helm middleware utility
│   ├── decorate-requests.py # Incomplete requests API-wrapper example
│   └── getcdn-realip.go     # Cloudflare/CloudFront IP-range snapshot utility
└── .github/workflows/       # CI: make test + ShellCheck
```

## Shell conventions

- New Bash scripts use `#!/bin/bash`, `set -euo pipefail`, and `name() {` functions; keep compatibility with macOS system Bash 3.2 unless a newer Bash requirement is explicit. Existing `helm-middleware.sh` uses `set -e` + `pipefail` without nounset and still uses `function name()`; do not assume all legacy scripts already follow the convention.
- Shell completion caches at `~/.cache/{zsh,bash}-{kubectl,helm,cf,limactl,colima,herdr}-completion` — regenerated weekly via `find -mtime +7`. Delete to force refresh.
- `cf` = Cloudflare CLI, installed via `bun install -g cf` → `~/.bun/bin`.
- fzf integration runs near the end of each rc file (`source <(fzf --zsh)` in zsh, `eval "$(fzf --bash)"` in bash) — provides `Ctrl-R` history search, `Ctrl-T` file picker, and `Alt-C` cd; independent from nvim's fzf-lua.
- zsh prompt uses Powerlevel10k (`powerlevel10k/powerlevel10k`); repo stores config as `dotfiles/zshrc/p10k.zsh`, linked by `make zsh` to `~/.p10k.zsh`.
- Initialize Homebrew by probing `/opt/homebrew/bin/brew`, `/usr/local/bin/brew`, then `/home/linuxbrew/.linuxbrew/bin/brew`. Gate Brew paths on `[[ -n "${HOMEBREW_PREFIX:-}" && -d "$HOMEBREW_PREFIX/..." ]]`.
- `~/.local/bin` is added by zshrc/bashrc after Homebrew initialization when present. Bash relies on the Bun PATH section to find `cf` in `~/.bun/bin`.
- On Linux, zshrc/bashrc add Homebrew's keg-only ICU library directory (`$HOMEBREW_PREFIX/opt/icu4c/lib`) to `LD_LIBRARY_PATH` when installed; this is required by .NET tools such as the Marksman Markdown LSP. Keep this Linux-only, preserve existing entries, and avoid duplicates when sourcing repeatedly.
- nvm: zshrc/bashrc load official nvm via `NVM_DIR="${NVM_DIR:-$HOME/.nvm}"` first, then `$HOMEBREW_PREFIX/opt/nvm` as fallback.
- AWS CLI: zshrc/bashrc enable `aws_completer` when present, set `AWS_PROFILE=default`, and set `AWS_PAGER=""`.
- PATH dedup: zsh uses `typeset -U PATH` after PATH setup and before loading `~/.p10k.zsh`; bash uses a final `awk` dedup before attaching ble.sh.

- Bash skips noninteractive sessions. Optional ble.sh loads from `~/.local/share/blesh/ble.sh` with `--attach=none` before oh-my-bash and attaches last; installation is manual and requires Bash 4+, unlike macOS system Bash 3.2.
- Both shell configs register installed Homebrew Docker Compose/Buildx binaries under `~/.docker/cli-plugins/`, using platform-specific symlink flags.
- Both expose Go, Bun, Rust, Java, and database-client executable paths when applicable. Keep Homebrew-dependent additions conditional. Neovim uses tools from PATH; do not add Mason's bin directory.
- `setproxy` / `unsetproxy` manage proxy environment variables; `setbrew` / `unsetbrew` manage Homebrew mirrors. `singbox-dns-on/off` are macOS-only Wi-Fi DNS helpers.

## Comment style

- **Shell scripts**: English comments, POSIX function style `name() {`
- **tmux.conf**: Section headers use `# -- section name ---...` (currently 80 chars total)
- **zshrc**: Section headers use `# -------------------------` / `# Title` / `# -------------------------`
- **Commented-out code**: Always use `# ` with a space after `#`

## Brewfile strategy

- `homebrew/Brewfile-macos` — macOS default. `homebrew/Brewfile-macos-work` — DevOps extras (k8s, helm, argocd). `homebrew/Brewfile-linux-common` — full Linux/WSL bundle, including taps, formulae, supported casks, editor extensions, and language-installed tools.
- `brew_install` and `brew_dump` share `BREW_ENV`, resolved lazily by `scripts/brew-env.sh`: command line / environment > saved `.brew-env` (git-ignored, per clone) > one-time prompt (macOS only, default `macos`) > default for non-TTY runs. Linux/WSL has only `linux-common` and never prompts. `help` / `test` and dry runs (`make -n`, `--dry-run`, `--just-print`, detected from `MAKEFLAGS`) use `brew-env.sh -n` and never prompt or save; `brew-env.sh -f` re-selects. `brew-env.sh` owns the per-host environment list (`-l` lists, `-c ENV` validates). Environments incompatible with the host OS are rejected. Explicit `BREWFILE` overrides the path and skips the environment check.
- Dump only the current machine’s environment; Linux/WSL must use `--no-winget`. Dump overwrites the selected file: inspect the diff before committing. `brew_dump` must not install packages.
- Commands and maintenance details: [homebrew/README.md](homebrew/README.md).
- Shared packages exist independently in each file (no shared base).
- **Linux bootstrap layer** (`scripts/init.sh`, distro from `/etc/os-release` `ID`/`ID_LIKE`): system pkgs required to install Homebrew itself plus font infra — Debian uses `build-essential procps curl file git fontconfig zsh`, Fedora uses `gcc gcc-c++ make procps-ng curl file git fontconfig zsh`. Everything beyond bootstrap (tmux, neovim, fzf, ripgrep, …) goes through `Brewfile-linux-common`. zsh comes from the system package manager (not Homebrew) so it lives in `/etc/shells` and can be a login shell.

## Makefile symlink conventions

- Link with `@$(LINK) SOURCE TARGET` (`scripts/link.sh`), never raw `ln`: it creates parent directories, skips a link that already points at SOURCE, replaces other symlinks, and moves a real file/directory to `TARGET.bak.<timestamp>` first. Raw `ln -sf` fails on a non-empty directory on macOS and silently nests the link inside it on GNU/Linux. A missing SOURCE fails the target.
- The Makefile exports brew's bin directory on `PATH` when `$(BREW)` exists, so recipes (e.g. `dot_config` running `nvim`) work in a shell that never ran `brew shellenv`.
- Remote installers go through `$(call RUN_INSTALLER,...)` / `$(call SHELL_FRAMEWORK,...)`: download to a temp file and fail on download errors (never `sh -c "$(curl ...)"`, which succeeds on an empty script); a framework counts as installed only when its marker file exists, and an incomplete directory is moved to `*.bak.<timestamp>` before reinstalling (a failed move or an existing backup name stops the recipe). Assign `brew shellenv` output before `eval` so its failure is not masked.
- `dot_config` runs `nvim --headless "+Lazy! restore" +qa`: missing plugins install at startup, then restore waits for every plugin to reach its `lazy-lock.json` commit. Restore rewrites the lockfile through the `~/.config/nvim` symlink with the pinned commits (verified on a fresh data directory: all 16 entries, lazy.nvim included, at their locked commits and the file byte-identical after the first and second run). `core/lazynvim.lua` bootstraps lazy.nvim at the commit in `lazy-lock.json` (falling back to `--branch=stable` without an entry), removes a partial clone on failure, and exits 1 without waiting for a key in headless runs. Never use `Lazy! sync` there: it upgrades plugins and commits new revisions into the repo lockfile. Treesitter parser installs are async and may finish on first interactive launch.
- First-run work and all prompts belong in `scripts/init.sh` (system packages, Homebrew, Git identity, Brewfile choice, login shell); Makefile targets assume it ran and stay unattended. The only fallback prompt is `brew-env.sh` when no `.brew-env` is saved. Interactive logic lives in `scripts/*.sh`, where ShellCheck covers it; helper scripts must not block non-TTY runs: report what is missing and exit 0 unless the step cannot continue.
- New targets follow `dot_config`:
  - `##` description uses `Install <name> (item1 / item2 / ...)`.
  - Open with `@echo "##### Install <name> start #####"`; close with `@echo "##### Install <name> end   #####"` (three spaces after `end` align the banners).
  - Multi-category targets print `@echo ">>> <category>"` before each group (e.g. editor / git / terminal / multiplexer / coding-agent).
  - Sort symlink rows alphabetically within each category, use Makefile variables, and omit per-row `>>> X` echoes.

## Tmux config (`dotfiles/tmux/tmux.conf`)

### Plugins (via TPM)

| Plugin | Purpose |
| ------ | ------- |
| `tmux-plugins/tpm` | Plugin manager (auto-bootstrapped via `if "test ! -d ..."` block at bottom) |
| `tmux-plugins/tmux-resurrect` | Session save / restore |
| `catppuccin/tmux#v2.3.2` | Theme + widget framework (pinned to v2.3.2; bumps require manually editing tag) |

### Status Bar Architecture

- Theme: **catppuccin mocha** (`@catppuccin_flavor "mocha"`). Visually deliberately different from the Solarized terminal and TokyoNight nvim palettes — accepted color-clash.
- Window pill style: `@catppuccin_window_status_style "rounded"` (default; explicit for clarity).
- Position: top, left-justified (explicit `status-position` / `status-justify` settings).
- Widget composition is done via append-mode `set -ag`/`set -agF` on `status-left` and `status-right` referencing `#{E:@catppuccin_status_<name>}`. The `E:` prefix expands the format twice — needed for catppuccin to interpolate its color slots.
- **Left**: `session` only. Session module has a built-in prefix indicator (`#{?client_prefix,#{E:@thm_red},#{E:@thm_green}}`) — the session pill turns red when `C-z` is held; no separate prefix-highlight needed.
- **Right**: `application` → `date_time`. Each pill self-colors via theme slots (thm_maroon / thm_pink etc.). The `application` module reads `#{pane_current_command}` and needs no extra plugin.
- **Window pills**: `@catppuccin_window_text " #W"` + `@catppuccin_window_current_text " #W"` are explicitly set so the window LABEL (set by `rename-window` / `automatic-rename`) shows — catppuccin's default is `#T` (pane title), a different concept entirely. `@catppuccin_window_flags "icon"` enables Nerd Font glyphs for zoom/bell/activity flags.
- Module configs live in `~/.tmux/plugins/tmux/status/<name>.conf` after TPM clones the plugin; customize by setting `@catppuccin_<module>_*` vars BEFORE the TPM run line at the bottom of `tmux.conf`.

### Gotcha: catppuccin v2 vs v0.3 Syntax

catppuccin/tmux had a major rewrite at v2 — config keys, module names, and the `#{E:@catppuccin_status_*}` interpolation pattern all changed. **Do not copy snippets from old tutorials**; check the version against `~/.tmux/plugins/tmux/CHANGELOG.md`. v2 modules use `#{E:...}` (double expansion) — single `#{...}` will render literal text.

### Gotcha: Plugin Name Collision Under TPM

The catppuccin repo is `catppuccin/tmux`, which TPM clones to `~/.tmux/plugins/tmux/` (just `tmux`, owner stripped). Another plugin with the repository name `tmux` would collide with this directory; retain the path when inspecting installed modules.

### Input and navigation

- Prefix: `C-z` (press twice to send a literal `C-z` to the pane); prefix + `r` reloads the config. TPM: prefix + `I` installs, prefix + `U` updates plugins.
- CSI-u forwarding uses `extended-keys on`, `extended-keys-format csi-u`, and `terminal-features extkeys`; preserve these for modified keys in TUI apps.
- `M-1`…`M-9` select tmux windows; prefix + digits select panes. `M-c` creates a window, `M-q` kills a pane, `M-z` zooms, and prefix + `v` / `s` splits.
- `M-h/j/k/l` always moves tmux panes (no Vim detection); Neovim splits use its own `<C-w>` keys.
- `set -ag terminal-overrides ",*256col*:RGB"` advertises truecolor.
- `set -g focus-events on` is required for nvim autoread.
- tmux-sensible was removed; defaults are set explicitly.

## Herdr config (`dotfiles/herdr/config.toml`)

- herdr is a terminal workspace manager for AI coding agents, used inside Ghostty in place of tmux. Only `config.toml` is linked to `~/.config/herdr/config.toml` by `make dot_config` (multiplexer category); that directory also holds sockets, logs, and session state, so never link the whole directory.
- Sets the herdr prefix to `ctrl+z` (`[keys] prefix`, matching tmux) and layers tmux habits on top: `alt+c` new tab, `alt+1..9` switch tab, `alt+q` close pane, `alt+z` zoom, `prefix s` split down, `prefix r` reload config, `prefix ctrl+c` new workspace, `prefix Tab` / `prefix shift+Tab` cycle workspaces. `prefix d` detaches and `prefix ,` renames the tab. Displaced defaults: settings `prefix shift+s`, resize mode `prefix shift+r`, pane cycling unbound. herdr has no send-prefix action, so a literal `ctrl+z` (job suspend) cannot reach a pane.
- `alt+h/j/k/l` (and `prefix h/j/k/l`) focus herdr panes, matching tmux; Neovim does not bind these keys, so splits inside it use `<C-w>` keys.
- Right-click opens herdr's pane menu (no plain right-click paste option); Shift+right-click reaches Ghostty's `right-click-action = paste`.
- Validate with `herdr config check`; apply with `herdr server reload-config`. Agent integrations (`herdr integration install <agent>`) write hooks into agent configs such as `dotfiles/claude/settings.json` with absolute home paths.
- Do not run tmux inside a herdr pane: agents in it are not detected, and both use the `C-z` prefix.

## Neovim config (`dotfiles/nvim/`)

## Architecture

- **Plugin manager**: lazy.nvim (bootstrapped in `core/lazynvim.lua`); plugin fetches use `git.filter = false` and `git.timeout = 1200` for slow links. The initial lazy.nvim bootstrap uses `--filter=blob:none` and checks out the `lazy.nvim` commit from `lazy-lock.json` (`--branch=stable` only when the lockfile has no entry)
- **Leader key**: `<Space>`, local leader: `\`
- **Color scheme**: tokyonight.nvim (`night` style, transparent background / sidebars / floats); lualine uses the `tokyonight` theme
- **Minimum Neovim**: 0.12 (native `autocomplete` and completion sources). TUI uses `vim._core.ui2`.
- **Config loading order**: `init.lua` → `core/option.lua` → `core/keymap.lua` → `core/autocmd.lua` → `core/completion.lua` → `plugins/lsp.lua` → `core/lazynvim.lua`, using native `require` so module errors are reported directly. Native server definitions and activation live in `plugins/lsp.lua`. lazy.nvim explicitly imports the other plugin spec modules; register new spec modules in `core/lazynvim.lua`.

### Plugin Specs (`lua/plugins/`)

| File         | Plugins                                                                                                     | Purpose                                                                              |
| ------------ | ----------------------------------------------------------------------------------------------------------- | ------------------------------------------------------------------------------------ |
| `ui.lua`     | snacks.nvim, tokyonight.nvim, lualine, outline.nvim, render-markdown.nvim, which-key                         | QoL (input/notifier/bigfile/quickfile/words/rename/scope), colorscheme, statusline, outline, markdown rendering, keybinding hints |
| `format.lua` | conform.nvim                                                                                               | External formatters, save and manual formatting                                      |
| `lsp.lua`    | Native configuration (required directly by `init.lua`)                                                       | Native LSP server configuration, completion attachment, and buffer keymaps            |
| `editor.lua` | nvim-treesitter (`main` branch), treesitter-textobjects (`main` branch), nvim-surround, nvim-autopairs      | Syntax, textobjects, surround, autopairs (requires `tree-sitter` CLI)                |
| `nav.lua`    | fzf-lua, nvim-tree, auto-session                                                                            | Fuzzy finder, file explorer, session management                                      |

`lazy-lock.json` records plugin revisions. This is a custom lazy.nvim configuration; the LazyVim distribution is not loaded, and its old `lazyvim.json` metadata has been removed. Auto-session disables automatic saves and suppresses `/`, `~/`, `~/Projects`, and `~/Downloads`.

### LSP Servers (native API, tools installed with Homebrew)

`plugins/lsp.lua` defines `bashls`, `lua_ls`, `pylsp`, `gopls`, and `tsc` with `vim.lsp.config()` and activates them with `vim.lsp.enable()`. Each definition specifies the executable, filetypes, and project root markers. `init.lua` requires this module directly, and lazy.nvim excludes it from its spec imports to avoid duplicate configuration. No external LSP or completion dependencies are required.

All three Brewfiles include `bash-language-server`, `lua-language-server`, `python-lsp-server` (`pylsp`), `gopls`, and `typescript`. LuaLS reads Neovim's bundled API/type definitions from `VIMRUNTIME`, while projects with `.luarc.json` / `.luarc.jsonc` keep their own settings. TypeScript 7+ runs its own server with `tsc --lsp --stdio`, covering JavaScript and JSX/TSX; the older `typescript-language-server` wrapper needs TypeScript <= 6 and is not configured.

Formatters and linters are installed externally with Homebrew and resolved from PATH. All three Brewfiles include `prettier`. Neovim does not install tools. BashLS uses installed ShellCheck for diagnostics; other standalone linters are not automatically run just because they are installed.

### Formatters (via conform.nvim, format-on-save)

- Lua: `stylua` | Go: `gofmt` | Python: `ruff_fix` followed by `ruff_format`
- Shell (`sh` / `bash`): `shfmt` | TOML: `taplo`
- Markdown/JSON/JSONC/YAML/JavaScript/TypeScript (including JSX/TSX): `prettier`

Format-on-save has a 500 ms timeout with LSP fallback. `<leader>cf` calls Conform (document or visual selection) with the same LSP fallback, including buffers without an attached server.

`core/completion.lua` enables native `autocomplete`, sourcing LSP via `omnifunc` (`o`) and current/loaded buffers (`.`, `w`, `b`). `LspAttach` enables `vim.lsp.completion` to apply completion edits/imports and expand snippets through `vim.snippet`. Ctrl-Space triggers completion; Tab / Shift-Tab select candidates or jump snippet placeholders; Enter accepts the first/selected candidate, Ctrl-Y also accepts, and Ctrl-E dismisses. nvim-autopairs leaves Enter to this mapping and still handles paired newlines. Command-line/search completion uses Neovim defaults.

### Treesitter Languages

`bash`, `html`, `go`, `gomod`, `gowork`, `gosum`, `json`, `lua`, `make`, `markdown`, `markdown_inline`, `python`, `yaml`, `vim`, `vue`

### Key Mappings (prefix groups)

| Prefix            | Group               | Examples                                                                 |
| ----------------- | ------------------- | ------------------------------------------------------------------------ |
| `<leader>c`       | Code (LSP)          | `ca` action, `cd` declaration, `cD` definition, `cn` rename symbol (LSP), `cr` rename file (snacks, LSP-aware), `cf` format |
| `<leader>d`       | Diagnostics         | `dof` show diagnostics message, `dqf` open diagnostics location list          |
| `<leader>f`       | Find / File         | `ff` find files, `fg` live grep, `fb` buffers, `fh` help, `fn` new file  |
| `<leader>n`       | Notifications       | `nh` history, `nd` dismiss (snacks.notifier)                             |
| `<leader>s`       | Session             | `ss` search, `sw` save, `sq` quit all                                    |
| `<leader>w`       | Windows             | `ws` split below, `wv` split right, `wd` close                           |
| `<leader><tab>`   | Jumplist / Tab      | `h` jump back, `l` jump forward, `j` first tab, `k` last tab             |
| `<leader>e`       | Explorer            | Toggle nvim-tree |
| `<leader>o`       | Outline             | Toggle document outline (right sidebar, treesitter-backed for markdown)  |
| `]]` / `[[`       | Reference Nav       | Next / previous reference of word under cursor (snacks.words)            |
| `[b` / `]b`       | Buffer Cycle        | Previous / next buffer (Neovim built-in)                                 |

## Coding agent config

- Claude Code: `~/.claude/settings.json` (symlinked from `dotfiles/claude/settings.json`); `dotfiles/claude/env.example` is the provider/model env template for Anthropic-compatible endpoints such as Moonshot/Kimi and GLM.
- Codex: `~/.codex/config.toml` (symlinked from `dotfiles/codex/config.toml`)
- Codex config registers the `hashicorp` marketplace from `hashicorp/agent-skills` at a pinned Git revision. Plugin entries `build-web-apps@openai-curated`, `superpowers@openai-curated`, and `terraform@hashicorp` are explicitly disabled.
- OpenCode: `~/.config/opencode/opencode.json` (symlinked from `dotfiles/opencode/opencode.json`)
- Pi: `~/.pi/agent/settings.json` (symlinked from `dotfiles/pi/settings.json`); `pi-coding-agent` is installed through Homebrew and included in all three Brewfiles.
- OpenCode currently enables no plugins (the `oh-my-openagent@latest` plugin was removed from the global config).
- Pi uses Bun for package commands; installed extension packages are listed in `dotfiles/pi/settings.json`.
- Claude settings include the `rtk hook claude` Bash hook and a custom status line using `jq`.
- Provider `env.example` files are manual examples, not loaded or symlinked by Makefile. Select the relevant provider block rather than sourcing all examples together.
- Linked by `make dot_config` (coding-agent category). It links individual settings files; it does not install the agent CLIs. There is no managed AWS config or Kimi CLI config in the current tree.

## Terminal appearance

- Font: JetBrainsMono Nerd Font Mono, size 17. All Brewfiles install `font-jetbrains-mono-nerd-font`; Linux `make brew_install` refreshes the font cache with `fc-cache -f` after a successful bundle install. SSH rendering uses the client terminal font; Windows-hosted WSL terminals require the font on Windows.
- Color scheme: Solarized Dark in terminals, TokyoNight (`night`) in Neovim, and catppuccin mocha in tmux.

## Utility scripts and manual files

- `generate-secret.sh`: default/password mode keeps the 13-character default and SHA256 checksum; lengths are 1–4096. `jwt` uses OpenSSL with HS256/384/512 (32/48/64 random bytes), `--format base64url|hex`, and `--raw` for a single secret line. Default JWT output is unpadded Base64URL. Password checksums are not password-storage hashes. Preserve legacy numeric length calls and nonzero errors for invalid arguments.
- `init.sh`: one-time interactive machine init. macOS: waits for Command Line Tools (`xcode-select --install`). Linux: when packages are missing, runs `sudo apt-get update` then `apt-get install` (Debian/Ubuntu) or `dnf install`. Then installs Homebrew if absent (installer downloaded to a temp file and run only after a complete download), runs `git-identity.sh`, `brew-env.sh` (assigned before printing so a cancel/failure stops init), and `login-shell.sh zsh` (optional: a failure, e.g. no `chsh`, only warns). Then prints next steps, or with `--all` evals `brew shellenv` (output assigned first so a failure stops init) and runs `make all` and `make zsh` itself. Refuses root (Homebrew does too) and non-TTY stdin; every step checks state first, so re-runs are safe.
- `git-identity.sh`: writes only `user.name` / `user.email` via `git config --file ~/.gitconfig` (never `--global`, which could write through the repo-linked XDG file). Skips when both are set; `-f` re-prompts with current values as defaults; non-TTY runs warn and exit 0. Called by `init.sh`. Shared Git settings belong in the repo; per-machine identity stays in `~/.gitconfig`.
- `herdr-layout.sh`: recreates the herdr workspace/tab layout declared in its `LAYOUT` table (`$HOME`-relative, single-pane tabs) through the herdr CLI; requires a running herdr server and `jq`. Workspaces whose label exists are skipped; `-n` dry-runs, `-s NAME` targets a named session. It replaces syncing `~/.config/herdr/session.json`, which is per-machine runtime state (absolute paths, agent session IDs) and must not be linked or committed.
- `login-shell.sh`: picks the first `zsh` path listed in `/etc/shells`, reads the real login shell (`dscl` on macOS, `getent` on Linux), and asks before `chsh`. Non-TTY runs only print the command; a missing `chsh` fails with an install hint. Asked by `init.sh`; `make zsh` calls it with stdin from `/dev/null`, so it only prints the `chsh` hint.
- `brew-env.sh`: prints the resolved Homebrew environment on stdout (prompts on stderr) for Makefile `$(shell ...)`. Owns the per-host environment list (first = default). EOF at the prompt aborts without saving. Only `-f` (and saving a prompted choice) writes `.brew-env`: `-n` previews (`make test`, `make -n`) and normal resolution never write. An unsupported saved value fails with a hint to rerun with `-f` on macOS; previews and single-environment hosts (Linux) ignore it in memory with a warning. `-f` replaces the file only after a successful choice (cancel keeps it) and removes a stale file on Linux.
- `link.sh`: see Makefile symlink conventions; prints `ok` / `link` / `backup` per row.
- `trash.sh`: moves files to `~/.Trash` on macOS or `${XDG_DATA_HOME:-$HOME/.local/share}/Trash/files` on Linux. Linux mode does not write `.trashinfo` metadata; it is a move helper, not a complete desktop trash implementation.
- `helm-middleware.sh`: operates on the preconfigured `my-repo` Helm repository, namespaces `dev/test/uat`, and middleware `kafka/redis/redis-cluster/rocketmq`. Install/uninstall affect the selected Kubernetes cluster.
- `decorate-requests.py` is an incomplete requests API-wrapper example with an existing syntax error in `action_post`, not a runnable utility. `getcdn-realip.go` fetches provider IP ranges, reads/writes `realip.json` in the working directory, and appends `all.log`; it requires initialized JSON and contains placeholder integration settings. CI does not validate Python or Go scripts.
- `dotfiles/pgpass` is installed manually as `~/.pgpass` with mode `600`; Makefile does not link it.
- `appfiles/` contains manual backups (AutoHotkey v2 on Windows, Folo OPML, Sublime Text, VS Code, and ZeroOmega). Do not treat these as bootstrap-managed configs.

## Verification

- Run `make test`, `shellcheck scripts/*.sh`, and `git diff --check` for relevant changes. For shell changes also use `bash -n` / `zsh -n` without sourcing interactive configs.
- Exercise changed utility behavior separately: CI only checks Makefile variable resolution and ShellCheck. For secret generation, check lengths, encodings, checksums, raw output, and invalid arguments without logging generated secrets.
- Use source configs as the authority when refreshing the tables above; keep README usage descriptions consistent with Makefile and this file.
