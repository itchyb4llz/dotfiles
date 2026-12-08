#!/usr/bin/env bash
# space-template: give a new herdr workspace the jajdollesin layout: one full-width
# shell on top and a shorter one under it. Every pane is a plain shell in $HOME;
# nothing is started in them.
#
#     +----------------------------------+
#     |  shell (72.5%)                   |
#     |                                  |
#     +----------------------------------+
#     |  shell (27.5%)                   |
#     +----------------------------------+
#
# Runs on workspace.created. Only a workspace that is still one plain shell is
# touched, so ones made with an agent or a layout already in them are left alone.
set -uo pipefail

# herdr runs plugin commands with a minimal PATH.
export PATH="$HOME/.local/bin:/usr/local/bin:/usr/bin:/bin:${PATH:-}"
H="${HERDR_BIN_PATH:-herdr}"

TOP_RATIO=0.725 # share of the height for the top pane (jajdollesin: 37 of 51 rows)

log() { echo "space-template: $*" >&2; }

ws=$(jq -r '.data.workspace.workspace_id // empty' <<<"${HERDR_PLUGIN_EVENT_JSON:-}")
[ -n "$ws" ] || { log "no workspace in event"; exit 0; }

panes=$("$H" pane list --workspace "$ws") || exit 0
[ "$(jq '.result.panes | length' <<<"$panes")" = 1 ] || exit 0
root=$(jq -r '.result.panes[0].pane_id' <<<"$panes")
cwd=$(jq -r '.result.panes[0].foreground_cwd // .result.panes[0].cwd // empty' <<<"$panes")

# A plain shell, or nothing in the foreground yet because it is still starting.
fg=$("$H" pane process-info --pane "$root" |
  jq -r '.result.process_info.foreground_processes[0] | (.argv[0] // .name // empty)' | sed 's|.*/||; s|^-||')
case "$fg" in "" | fish | bash | zsh | sh | nu) ;; *) exit 0 ;; esac

# --ratio is the share the split pane keeps. The top pane keeps the focus.
"$H" pane split "$root" --direction down --ratio "$TOP_RATIO" --cwd "$HOME" --no-focus > /dev/null ||
  { log "split down failed"; exit 1; }

# The first shell started in the folder the workspace was made from (new_cwd = "follow").
# The leading space keeps the cd out of fish's history.
[ "$cwd" = "$HOME" ] || "$H" pane run "$root" " cd ~; clear" > /dev/null
