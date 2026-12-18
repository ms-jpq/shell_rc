#!/usr/bin/env -S -- bash -Eeuo pipefail -O inherit_errexit -O dotglob -O nullglob -O extglob -O failglob -O globstar

set -Eeuo pipefail
shopt -s inherit_errexit
shopt -u failglob

TITLE="$1"
MESSAGE="$2"

if [[ -z $TITLE && -z $MESSAGE ]]; then
  exit 0
fi

SOCK=({"${TMPDIR:-/tmp}",/tmp}/kitty.*.sock)

ARGV=(
  /Applications/kitty.app/Contents/MacOS/kitten @
  --to "${KITTY_LISTEN_ON:-unix:${SOCK[0]}}"
  --
  kitten notify
  -- "$TITLE" "$MESSAGE"
)

exec -- "${ARGV[@]}" < /dev/null
