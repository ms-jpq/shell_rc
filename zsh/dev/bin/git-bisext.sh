#!/usr/bin/env -S -- bash -Eeuo pipefail -O inherit_errexit -O dotglob -O nullglob -O extglob -O failglob -O globstar

set -Eeuo pipefail
shopt -s inherit_errexit

GOOD="$1"
BAD="$2"
shift -- 2

git bisect start "$BAD" "$GOOD"
git bisect run "$@"
git bisect log
git bisect reset
