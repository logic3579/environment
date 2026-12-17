#!/bin/bash
# Ask whether to make the given shell (default: zsh) the user's login shell.
set -euo pipefail

usage() {
    cat <<EOF
Usage: $(basename "$0") [shell]

Offer to change the login shell with chsh. The shell must be listed in /etc/shells.
EOF
}

# Login shell from the account database; $SHELL can be stale or inherited
current_login_shell() {
    case "$(uname -s)" in
    Darwin) dscl . -read "/Users/$(id -un)" UserShell | awk '{print $2}' ;;
    *) getent passwd "$(id -un)" | cut -d: -f7 ;;
    esac
}

# First candidate path for NAME that /etc/shells allows
find_allowed_shell() {
    local name="$1" candidate
    for candidate in "$(command -v "$name" 2>/dev/null || true)" "/bin/$name" "/usr/bin/$name"; do
        [[ -n "$candidate" && -x "$candidate" ]] || continue
        if grep -qx "$candidate" /etc/shells 2>/dev/null; then
            echo "$candidate"
            return 0
        fi
    done
    return 1
}

main() {
    local name="${1:-zsh}" target current answer
    if [[ "$name" == "-h" || "$name" == "--help" ]]; then
        usage
        return 0
    fi

    if ! target="$(find_allowed_shell "$name")"; then
        echo ">>> No $name listed in /etc/shells; install it or add its path there first." >&2
        return 1
    fi

    current="$(current_login_shell)"
    if [[ "$(basename "$current")" == "$name" ]]; then
        echo ">>> Login shell is already $current"
        return 0
    fi

    if [[ ! -t 0 ]]; then
        echo ">>> Login shell is $current; run 'chsh -s $target' to switch."
        return 0
    fi

    if ! command -v chsh >/dev/null 2>&1; then
        echo ">>> chsh not found; install it first (Fedora: sudo dnf install /usr/bin/chsh)." >&2
        return 1
    fi

    # EOF (Ctrl-D) counts as "no"
    read -r -p "Change login shell from $current to $target? [y/N] " answer || answer=""
    case "$answer" in
    [yY] | [yY][eE][sS])
        chsh -s "$target"
        echo ">>> Login shell changed to $target; it applies to new login sessions."
        ;;
    *) echo ">>> Login shell unchanged; run 'chsh -s $target' later to switch." ;;
    esac
}

main "$@"
