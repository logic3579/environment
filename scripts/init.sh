#!/bin/bash
# First-run machine initialization: everything `make` needs, plus every
# interactive choice, so that `make all` afterwards runs unattended.
#
#   macOS: Command Line Tools, Homebrew
#   Linux: system bootstrap packages (build tools, git, make, zsh, ...), Homebrew
#   Both:  Git identity prompt, Homebrew environment (Brewfile) choice,
#          offer to make zsh the login shell
#
# Safe to re-run: each step checks its state first. --all also runs
# `make all` and `make zsh` with brew on PATH (one-command setup).
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
HOMEBREW_INSTALL_URL="https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh"

usage() {
    cat <<EOF
Usage: $(basename "$0") [--all]

Prepare this machine for the repository Makefile, then run 'make all'.
Run as a regular user with sudo access, from an interactive terminal.

  --all  After preparing, put brew on PATH and run 'make all' and 'make zsh'
EOF
}

step() {
    echo
    echo "##### $* #####"
}

# macOS: git, make, and Homebrew all need the Command Line Tools
ensure_clt() {
    if xcode-select -p >/dev/null 2>&1; then
        echo ">>> Command Line Tools already installed"
        return 0
    fi
    echo ">>> Installing Command Line Tools; finish the system dialog to continue (Ctrl-C to abort)"
    xcode-select --install >/dev/null 2>&1 || true
    until xcode-select -p >/dev/null 2>&1; do
        sleep 5
    done
    echo ">>> Command Line Tools installed"
}

# Linux: packages Homebrew needs, plus make, git, fontconfig, and zsh (login shell)
ensure_linux_packages() {
    local id_like="" pkgs="" install="" refresh="" p missing=""
    if [[ -r /etc/os-release ]]; then
        # shellcheck disable=SC1091
        id_like="$(. /etc/os-release && echo "${ID:-} ${ID_LIKE:-}")"
    fi
    case " $id_like " in
    *" debian "* | *" ubuntu "*)
        pkgs="build-essential procps curl file git fontconfig zsh"
        # apt-get: stable CLI for scripts; refresh lists first, fresh images often have none
        install="apt-get install -y"
        refresh="apt-get update"
        for p in $pkgs; do
            [[ "$(dpkg-query -W -f='${db:Status-Status}' "$p" 2>/dev/null)" == installed ]] || missing="$missing $p"
        done
        ;;
    *" fedora "* | *" rhel "*)
        pkgs="gcc gcc-c++ make procps-ng curl file git fontconfig zsh"
        install="dnf install -y"
        for p in $pkgs; do
            rpm -q --quiet "$p" || missing="$missing $p"
        done
        ;;
    *)
        echo "Unsupported Linux distribution ($id_like); expected Debian/Ubuntu or Fedora/RHEL." >&2
        return 1
        ;;
    esac

    if [[ -z "$missing" ]]; then
        echo ">>> Bootstrap packages already installed"
        return 0
    fi
    echo ">>> Installing bootstrap packages:$missing"
    # shellcheck disable=SC2086 # intentional word splitting of the command and package list
    if [[ -n "$refresh" ]]; then
        sudo $refresh
    fi
    # shellcheck disable=SC2086
    sudo $install $missing
}

find_brew() {
    local candidate
    for candidate in "$(command -v brew 2>/dev/null || true)" /opt/homebrew/bin/brew /usr/local/bin/brew /home/linuxbrew/.linuxbrew/bin/brew; do
        if [[ -n "$candidate" && -x "$candidate" ]]; then
            echo "$candidate"
            return 0
        fi
    done
    return 1
}

ensure_homebrew() {
    local brew installer
    if brew="$(find_brew)"; then
        echo ">>> Homebrew already installed at $brew"
        return 0
    fi
    echo ">>> Installing Homebrew"
    # Download completely before running: `bash -c "$(curl ...)"` would run a
    # truncated script after a dropped connection
    installer="$(mktemp)"
    # shellcheck disable=SC2064 # expand the (shell-quoted) path now
    trap "rm -f $(printf %q "$installer")" EXIT
    curl -fsSL "$HOMEBREW_INSTALL_URL" -o "$installer"
    /bin/bash "$installer"
    find_brew >/dev/null || {
        echo "Homebrew installation did not produce a brew executable." >&2
        return 1
    }
}

main() {
    local run_all=0 brew_env brew brew_shellenv
    case "${1:-}" in
    "") ;;
    --all) run_all=1 ;;
    -h | --help)
        usage
        return 0
        ;;
    *)
        usage >&2
        return 2
        ;;
    esac
    if [[ $# -gt 1 ]]; then
        usage >&2
        return 2
    fi
    if [[ "$(id -u)" -eq 0 ]]; then
        echo "Run as a regular user with sudo access; Homebrew refuses to install as root." >&2
        return 1
    fi
    if [[ ! -t 0 ]]; then
        echo "Run from an interactive terminal: this script asks for input." >&2
        return 1
    fi

    case "$(uname -s)" in
    Darwin)
        step "System prerequisites (Command Line Tools)"
        ensure_clt
        ;;
    Linux)
        step "System prerequisites (bootstrap packages)"
        ensure_linux_packages
        ;;
    *)
        echo "Unsupported operating system: $(uname -s)" >&2
        return 1
        ;;
    esac

    step "Homebrew"
    ensure_homebrew

    step "Git identity"
    "$SCRIPT_DIR/git-identity.sh"

    step "Homebrew environment"
    # Assign first: a failure inside an echo argument would not stop set -e
    brew_env="$("$SCRIPT_DIR/brew-env.sh")"
    echo ">>> Using Homebrew environment '$brew_env'"

    # Optional: never let a missing chsh (minimal Fedora/RHEL) abort the init
    step "Login shell"
    "$SCRIPT_DIR/login-shell.sh" zsh || echo ">>> Login shell step skipped; switch later with chsh." >&2

    brew="$(find_brew)"
    if [[ "$run_all" -eq 1 ]]; then
        step "make all && make zsh"
        # Assign first so a failing `brew shellenv` stops init (eval "" would succeed)
        brew_shellenv="$("$brew" shellenv)"
        eval "$brew_shellenv"
        make -C "$REPO_DIR" all
        make -C "$REPO_DIR" zsh
        step "Done"
        echo "Open a new terminal (or log in again) to start using the configured shell."
        return 0
    fi

    step "Done"
    cat <<EOF
Next steps (or rerun with --all to do them now):
  # Put brew on PATH in this shell (new shells get it from the linked rc files)
  eval "\$($brew shellenv)"
  cd $REPO_DIR
  # Packages + dotfiles, unattended
  make all
  # Shell framework: zsh (or make bash)
  make zsh
EOF
}

main "$@"
