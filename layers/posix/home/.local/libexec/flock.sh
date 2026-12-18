#!/usr/bin/env -S -- bash -Eeuo pipefail -O inherit_errexit -O dotglob -O nullglob -O extglob -O failglob -O globstar

set -Eeuo pipefail
shopt -s inherit_errexit

LOCK="$1"
shift -- 1

if command -v -- flock > /dev/null; then
  exec -- flock "$LOCK" "$@"
else
  exec -- "$@"
fi
