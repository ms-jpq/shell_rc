#!/usr/bin/env -S -- bash -Eeuo pipefail -O inherit_errexit -O dotglob -O nullglob -O extglob -O failglob -O globstar

set -Eeuo pipefail
shopt -s inherit_errexit

COLOURS=(green red blue white yellow cyan magenta black)
COLOUR="${COLOURS[$((RANDOM % ${#COLOURS[@]}))]}"

exec -- cmatrix -ab -u 3 -C "$COLOUR" "$@"
