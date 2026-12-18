#!/usr/bin/env -S -- bash -Eeuo pipefail -O inherit_errexit -O dotglob -O nullglob -O extglob -O failglob -O globstar

set -Eeuo pipefail
shopt -s inherit_errexit

cd -- "${0%/*}/.."

read -r -d '' -- JQ <<- 'JQ' || true
to_entries | map("\(.key) \($src[][.value])")[]
JQ

jq --raw-output --slurpfile src ./layers/posix/home/.config/ttyd/theme.json "$JQ" < ./layers/posix/home/.config/kitty/map.json
