#!/bin/bash
# Resolve the Homebrew environment (Brewfile suffix) for this machine.
# Prints the environment on stdout; prompts and notes go to stderr so
# Makefile $(shell ...) captures only the result.
#
# The choice is saved per clone in .brew-env (git-ignored), so brew_install
# and brew_dump agree without passing BREW_ENV each time.
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
STATE_FILE="$REPO_DIR/.brew-env"

usage() {
    cat <<EOF
Usage: $(basename "$0") [-f | -n] ENV [ENV ...]

ENV lists the environments supported on this host; the first is the default.

  (none)  Print the saved environment; otherwise prompt once and save it
  -f      Prompt again even if an environment is saved
  -n      Never prompt or save: print the saved environment or the default
EOF
}

is_supported() {
    local candidate="$1" env
    shift
    for env in "$@"; do
        [[ "$env" == "$candidate" ]] && return 0
    done
    return 1
}

# prompt_env ENV...: read a choice by number or name; empty input picks the default
prompt_env() {
    local i=1 env answer
    echo "Select the Homebrew environment for this machine:" >&2
    for env in "$@"; do
        if [[ "$i" -eq 1 ]]; then
            echo "  $i) $env (default)" >&2
        else
            echo "  $i) $env" >&2
        fi
        i=$((i + 1))
    done
    while :; do
        # EOF (Ctrl-D) aborts instead of silently saving the default
        if ! read -r -p "Choice [1]: " answer; then
            echo >&2
            echo ">>> No choice read; nothing saved." >&2
            return 1
        fi
        answer="${answer:-1}"
        if [[ "$answer" =~ ^[0-9]+$ ]] && [[ "$answer" -ge 1 && "$answer" -le $# ]]; then
            echo "${!answer}"
            return 0
        fi
        if is_supported "$answer" "$@"; then
            echo "$answer"
            return 0
        fi
        echo "Enter 1-$# or one of: $*" >&2
    done
}

main() {
    local mode="" saved="" choice
    while getopts ":fnh" opt; do
        case "$opt" in
        f) mode="force" ;;
        n) mode="noprompt" ;;
        h)
            usage
            return 0
            ;;
        *)
            usage >&2
            return 2
            ;;
        esac
    done
    shift $((OPTIND - 1))

    if [[ $# -eq 0 ]]; then
        usage >&2
        return 2
    fi

    if [[ -f "$STATE_FILE" ]]; then
        saved="$(tr -d '[:space:]' <"$STATE_FILE")"
        if ! is_supported "$saved" "$@"; then
            echo "Saved environment '$saved' in $STATE_FILE is not supported here ($*); rerun with -f." >&2
            return 1
        fi
    fi

    if [[ -n "$saved" && "$mode" != "force" ]]; then
        echo "$saved"
        return 0
    fi

    # A single option needs no prompt and no saved state
    if [[ $# -eq 1 || "$mode" == "noprompt" ]]; then
        echo "${saved:-$1}"
        return 0
    fi

    if [[ ! -t 0 ]]; then
        echo ">>> No saved Homebrew environment and stdin is not a terminal; using default '$1'." >&2
        echo "$1"
        return 0
    fi

    choice="$(prompt_env "$@")"
    echo "$choice" >"$STATE_FILE"
    echo ">>> Saved Homebrew environment '$choice' to $STATE_FILE" >&2
    echo "$choice"
}

main "$@"
