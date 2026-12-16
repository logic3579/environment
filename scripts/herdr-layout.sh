#!/bin/bash
# Recreate the herdr workspace/tab layout on a running herdr server.
# Workspaces whose label already exists are skipped, so reruns are safe.
set -euo pipefail

# Layout: workspace label | workspace cwd | tab label | tab cwd
# The first tab row of a workspace renames its root tab, which opens in the
# workspace cwd (its tab cwd column is informational); later rows add tabs.
LAYOUT="
logic-env|$HOME/Projects/environment|claude|$HOME/Projects/environment
logic-env|$HOME/Projects/environment|codex|$HOME/Projects/private-env
logic-env|$HOME/Projects/environment|tmp|/tmp
logic3579-github|$HOME/Projects/logic3579.github.io|claude|$HOME/Projects/logic3579.github.io
logic3579-github|$HOME/Projects/logic3579.github.io|codex|$HOME/Projects/logic3579.github.io
optimus|$HOME/Projects/optimus|claude|$HOME/Projects/optimus
optimus|$HOME/Projects/optimus|codex|$HOME/Projects/optimus
optimus|$HOME/Projects/optimus|opencode|$HOME/Projects/optimus
"

SESSION=""
DRY_RUN=0

usage() {
    cat <<EOF
Usage: $(basename "$0") [-s SESSION] [-n] [-h]

Create the herdr workspaces and tabs defined in this script.
Start herdr first; existing workspaces with the same label are skipped.

  -s SESSION  target a named herdr session (default: the default session)
  -n          dry run: print what would be created
  -h          show this help
EOF
}

die() {
    echo "error: $*" >&2
    exit 1
}

hd() {
    if [[ -n "$SESSION" ]]; then
        herdr --session "$SESSION" "$@"
    else
        herdr "$@"
    fi
}

# Run a herdr API command and fail on a JSON error response.
api() {
    local out
    out=$(hd "$@") || die "herdr $* failed"
    if jq -e '.error' >/dev/null <<<"$out"; then
        die "herdr $*: $(jq -r '.error.message' <<<"$out")"
    fi
    printf '%s\n' "$out"
}

while getopts ":s:nh" opt; do
    case "$opt" in
    s) SESSION="$OPTARG" ;;
    n) DRY_RUN=1 ;;
    h)
        usage
        exit 0
        ;;
    :) die "option -$OPTARG requires an argument" ;;
    *) die "unknown option -$OPTARG (see -h)" ;;
    esac
done
shift $((OPTIND - 1))
[[ $# -eq 0 ]] || die "unexpected argument: $1 (see -h)"

command -v herdr >/dev/null 2>&1 || die "herdr not found in PATH"
command -v jq >/dev/null 2>&1 || die "jq not found in PATH"

existing=$(api workspace list | jq -r '.result.workspaces[].label')

current_ws=""
ws_id=""
skip_ws=0
while IFS='|' read -r ws ws_cwd tab tab_cwd; do
    [[ -n "$ws" ]] || continue

    if [[ "$ws" != "$current_ws" ]]; then
        current_ws="$ws"
        ws_id=""
        skip_ws=0
        if grep -qxF "$ws" <<<"$existing"; then
            echo ">>> workspace $ws exists, skipping"
            skip_ws=1
            continue
        fi
        [[ -d "$ws_cwd" ]] || echo ">>> warning: $ws_cwd missing, herdr falls back to its default cwd" >&2
        echo ">>> workspace $ws ($ws_cwd)"
        echo "    tab $tab ($tab_cwd)"
        [[ "$DRY_RUN" -eq 1 ]] && continue
        out=$(api workspace create --cwd "$ws_cwd" --label "$ws" --no-focus)
        ws_id=$(jq -r '.result.workspace.workspace_id' <<<"$out")
        root_tab=$(jq -r '.result.tab.tab_id' <<<"$out")
        api tab rename "$root_tab" "$tab" >/dev/null
        continue
    fi

    [[ "$skip_ws" -eq 1 ]] && continue
    echo "    tab $tab ($tab_cwd)"
    [[ "$DRY_RUN" -eq 1 ]] && continue
    api tab create --workspace "$ws_id" --cwd "$tab_cwd" --label "$tab" --no-focus >/dev/null
done <<<"$LAYOUT"
