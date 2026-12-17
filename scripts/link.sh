#!/bin/bash
# Idempotently symlink SOURCE to TARGET (file or directory).
# - TARGET already links to SOURCE: nothing to do
# - TARGET is another symlink: replace it
# - TARGET is a real file or directory: move it to TARGET.bak.<timestamp> first
# Avoids `ln -sf` pitfalls: macOS fails on a non-empty directory, and GNU ln
# silently creates TARGET/<name> inside an existing directory.
set -euo pipefail

usage() {
    echo "Usage: $(basename "$0") SOURCE TARGET" >&2
}

main() {
    if [[ $# -ne 2 ]]; then
        usage
        return 2
    fi

    local source="$1" target="$2" backup
    if [[ ! -e "$source" ]]; then
        echo "link: source not found: $source" >&2
        return 1
    fi

    mkdir -p "$(dirname "$target")"

    if [[ -L "$target" ]]; then
        if [[ "$(readlink "$target")" == "$source" ]]; then
            echo "ok      $target"
            return 0
        fi
        rm -f "$target"
    elif [[ -e "$target" ]]; then
        backup="$target.bak.$(date +%Y%m%d%H%M%S)"
        mv "$target" "$backup"
        echo "backup  $target -> $backup"
    fi

    ln -s "$source" "$target"
    echo "link    $target -> $source"
}

main "$@"
