#!/usr/bin/env -S -- bash -Eeuo pipefail -O inherit_errexit -O dotglob -O nullglob -O extglob -O failglob -O globstar

set -Eeuo pipefail
shopt -s inherit_errexit

PANE="$1"
BUF="send-text-$$-$RANDOM"
TM=(tmux -S "${__TMUX_ROOT_SOCKET__:-${TMUX%%,*}}")

"${TM[@]}" load-buffer -b "$BUF" -- -

CODE=0
"${TM[@]}" paste-buffer -r -p -d -b "$BUF" -t "$PANE" || CODE="$?"

if ! ((CODE)); then
  "${TM[@]}" send-keys -t "$PANE" -- Enter
fi

exit "$CODE"
