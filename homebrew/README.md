# Homebrew environments

Run these commands from the repository root. Each Brewfile is an independent
snapshot of its environment; there is no shared base file.

| Environment | Brewfile | Install | Update snapshot |
| --- | --- | --- | --- |
| Personal macOS | `Brewfile-macos` | `make brew_install` | `make brew_dump` |
| Work macOS | `Brewfile-macos-work` | `make brew_install` (choose `macos-work` once) | `make brew_dump` |
| Linux / WSL | `Brewfile-linux-common` | `make brew_install` | `make brew_dump` |

The environment is chosen once per machine and saved to `.brew-env` in the
repository root (git-ignored), so `brew_install` and `brew_dump` always use the
same Brewfile. On macOS the first run that needs it asks `macos` (default) or
`macos-work`; Linux / WSL always uses `linux-common` without asking. Non-interactive
runs without a saved choice use the default and save nothing. To change it:

```bash
scripts/brew-env.sh -f
```

Precedence: `BREW_ENV=…` on the command line or in the environment, then
`.brew-env`, then the prompt. Environments incompatible with the host OS are rejected.
`make help` and `make test` never prompt.

`make brew_install` requires Homebrew (installed by `scripts/init.sh`) and runs
`brew bundle install --file="..."`. This installs and, by default, upgrades
dependencies in the selected file.

All environments install `font-jetbrains-mono-nerd-font` through Homebrew.
Linux bootstrap packages include `fontconfig`; distribution-specific Powerline
font packages are not required. After a successful bundle install, `make brew_install`
refreshes the Linux font cache with `fc-cache -f`.

The configured font family is `JetBrainsMono Nerd Font Mono`. On a Linux desktop,
verify it with `fc-match 'JetBrainsMono Nerd Font Mono'`, restart the terminal,
and select that family if the terminal is not managed by this repository.
SSH sessions use the client terminal's font; WSL terminals running on Windows
need the font installed and selected on Windows.

`make brew_dump` requires Homebrew to already be installed and runs the corresponding
command below, without bootstrapping or installing packages:

```bash
# Personal macOS
brew bundle dump -f --file ./homebrew/Brewfile-macos

# Work macOS
brew bundle dump -f --file ./homebrew/Brewfile-macos-work

# Linux / WSL
brew bundle dump -f --no-winget --file ./homebrew/Brewfile-linux-common
```

Dump records the current machine's installed packages and overwrites the selected
file. Only dump into the matching environment's snapshot, then inspect its Git
diff before committing. Linux / WSL always excludes WinGet packages from dump.

`prettier` and `pi-coding-agent` are installed through Homebrew and included in
all three Brewfiles. To install them directly:

```bash
brew install prettier pi-coding-agent
```

Only the `cf` CLI is installed manually via `bun install -g cf`; it is not
recorded in the Brewfiles.

For a custom file, `BREWFILE` takes precedence over the environment's default path:

```bash
make brew_install BREWFILE=/path/to/Brewfile
make brew_dump BREWFILE=/path/to/Brewfile
```

The environment must still be valid for the host OS; dump flags follow the host
OS even when the file path is overridden.

Use `make test` to inspect resolved variables, or `make -n brew_install` / `make -n brew_dump`
to preview commands. Previews never prompt or save `.brew-env`: without a saved choice they show the
default environment. These also accept `BREW_ENV` and `BREWFILE` overrides.
