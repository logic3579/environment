#!/bin/bash
# Resolve the Homebrew environment (Brewfile suffix) for this machine.
# Prints the environment on stdout; prompts and notes go to stderr so
# Makefile $(shell ...) captures only the result.
#
# The choice is saved per clone in .brew-env (git-ignored), so brew_install
# and brew_dump agree without passing BREW_ENV each time. This script is the
# single source of the environments each host supports.
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
STATE_FILE="$REPO_DIR/.brew-env"

usage() {
    cat <<EOF
Usage: $(basename "$0") [-f | -n | -l | -c ENV]

  (none)  Print the saved environment; otherwise prompt once and save it
  -f      Prompt again even if an environment is saved (the file is replaced only
          after a successful choice; on a single-environment host a stale file is removed)
  -n      Read-only preview: never prompt or write; print the saved environment or
          the default, ignoring an unsupported saved value
  -l      List the environments supported on this host (first = default)
  -c ENV  Check that ENV is supported on this host
EOF
}

# Environments for this host; the first one is the default
supported_envs() {
    case "$(uname -s)" in
    Darwin) echo "macos macos-work" ;;
    Linux) echo "linux-common" ;;
    *)
        echo "Unsupported operating system: $(uname -s)" >&2
        return 1
        ;;
    esac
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
    local mode="" check="" saved="" choice envs
    while getopts ":fnlc:h" opt; do
        case "$opt" in
        f) mode="force" ;;
        n) mode="noprompt" ;;
        l) mode="list" ;;
        c)
            mode="check"
            check="$OPTARG"
            ;;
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

    envs="$(supported_envs)"
    # shellcheck disable=SC2086 # intentional word splitting of the env list
    set -- $envs

    case "$mode" in
    list)
        echo "$*"
        return 0
        ;;
    check)
        if [[ -n "$check" && "$check" != *" "* ]] && is_supported "$check" "$@"; then
            return 0
        fi
        echo "Unsupported Homebrew environment '$check' on $(uname -s); choose: $*" >&2
        return 1
        ;;
    esac

    # Only -f (and saving a prompted choice) ever writes STATE_FILE; previews
    # (-n, make test, make -n) and normal resolution stay read-only.
    local stale=0
    if [[ -f "$STATE_FILE" ]]; then
        saved="$(tr -d '[:space:]' <"$STATE_FILE")"
        if ! is_supported "$saved" "$@"; then
            stale=1
            if [[ "$mode" == "force" ]]; then
                saved=""
            elif [[ "$mode" == "noprompt" || $# -eq 1 ]]; then
                # Nothing to choose (single environment) or a preview: ignore in memory
                echo ">>> Ignoring unsupported saved environment '$saved' in $STATE_FILE; run $(basename "$0") -f to replace it." >&2
                saved=""
            else
                echo "Saved environment '$saved' in $STATE_FILE is not supported here ($*); rerun with -f." >&2
                return 1
            fi
        fi
    fi

    if [[ -n "$saved" && "$mode" != "force" ]]; then
        echo "$saved"
        return 0
    fi

    # A single option needs no prompt and no saved state; -f clears a stale file
    if [[ $# -eq 1 ]]; then
        if [[ "$mode" == "force" && "$stale" -eq 1 ]]; then
            rm -f "$STATE_FILE"
            echo ">>> Removed unsupported saved environment from $STATE_FILE" >&2
        fi
        echo "$1"
        return 0
    fi

    if [[ "$mode" == "noprompt" ]]; then
        echo "$1"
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
