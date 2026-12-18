#!/usr/bin/env -S -- bash -Eeuo pipefail -O inherit_errexit -O dotglob -O nullglob -O extglob -O failglob -O globstar

set -Eeuo pipefail
shopt -s inherit_errexit

: "${AERC_ACCOUNT?}"

exec -- touch -- ~/.local/state/isync/mbsync."$AERC_ACCOUNT".queue/trigger
