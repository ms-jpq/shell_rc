#!/usr/bin/env -S -- bash -Eeuo pipefail -O inherit_errexit -O dotglob -O nullglob -O extglob -O failglob -O globstar

set -Eeuo pipefail
shopt -s inherit_errexit
shopt -u failglob

CHANNEL="$1"
LABEL="mbsync.$CHANNEL"

EXEC=(
  timeout
  --preserve-status
  --kill-after 1s
  600s
  "$HOME/.local/bin/mbsync"
  -- "$CHANNEL"
)

{
  find ~/.local/state/isync/"$LABEL".queue -mindepth 1 -delete

  "${EXEC[@]}"
} 2>&1 | logger -t "$LABEL"
