#!/usr/bin/env -S -- bash -Eeuo pipefail -O inherit_errexit -O dotglob -O nullglob -O extglob -O failglob -O globstar

set -Eeuo pipefail
shopt -s inherit_errexit

APP="$1"
TITLE_REGEX="$2"
WORKSPACE="$3"

read -r -d '' -- JQ <<- 'JQ' || true
.[] | select(."app-name" == $app and (."window-title" | test($re))) | ."window-id"
JQ

ID="$(aerospace list-windows --all --json | jq -e --raw-output --arg app "$APP" --arg re "$TITLE_REGEX" "$JQ")"

exec -- aerospace move-node-to-workspace --window-id "$ID" "$WORKSPACE"
