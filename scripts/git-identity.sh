#!/bin/bash
# Prompt for the per-machine Git identity and store it in ~/.gitconfig.
# Shared Git settings live in the repository; only user.name / user.email are local.
set -euo pipefail

GITCONFIG="$HOME/.gitconfig"

usage() {
    cat <<EOF
Usage: $(basename "$0") [-f]

Set user.name and user.email in $GITCONFIG.
Skips when both are already set; -f prompts again with the current values as defaults.
EOF
}

get_value() {
    git config --file "$GITCONFIG" --get "$1" 2>/dev/null || true
}

# prompt_value KEY LABEL: read a value, keeping the current one on empty input
prompt_value() {
    local key="$1" label="$2" current value
    current="$(get_value "$key")"
    while :; do
        # EOF (Ctrl-D) aborts instead of re-prompting forever
        if [[ -n "$current" ]]; then
            read -r -p "$label [$current]: " value || { echo >&2; echo ">>> Aborted: no input for $label." >&2; return 1; }
            value="${value:-$current}"
        else
            read -r -p "$label: " value || { echo >&2; echo ">>> Aborted: no input for $label." >&2; return 1; }
        fi
        if [[ -z "$value" ]]; then
            echo "$label must not be empty." >&2
        elif [[ "$key" == "user.email" && "$value" != *@* ]]; then
            echo "$label must contain '@'." >&2
        else
            break
        fi
    done
    git config --file "$GITCONFIG" "$key" "$value"
}

main() {
    local force=0
    while getopts ":fh" opt; do
        case "$opt" in
        f) force=1 ;;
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

    if ! command -v git >/dev/null 2>&1; then
        echo "git not found; run 'make bootstrap' first." >&2
        return 1
    fi

    if [[ "$force" -eq 0 && -n "$(get_value user.name)" && -n "$(get_value user.email)" ]]; then
        echo ">>> Git identity already set: $(get_value user.name) <$(get_value user.email)>"
        return 0
    fi

    # Never block unattended runs; report what is missing instead
    if [[ ! -t 0 ]]; then
        echo ">>> Git identity incomplete and stdin is not a terminal; run $0 interactively." >&2
        return 0
    fi

    echo ">>> Configure Git identity in $GITCONFIG"
    prompt_value user.name "Git user.name"
    prompt_value user.email "Git user.email"
    echo ">>> Git identity set: $(get_value user.name) <$(get_value user.email)>"
}

main "$@"
