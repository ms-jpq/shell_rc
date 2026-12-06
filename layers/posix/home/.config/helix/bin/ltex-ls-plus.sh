#!/usr/bin/env -S -- bash -Eeuo pipefail -O inherit_errexit -O dotglob -O nullglob -O extglob -O failglob -O globstar

set -o pipefail
shopt -s inherit_errexit

exec -- "$HOME/.cache/helix-rt/more/ltex-plus.sh/bin/ltex-ls-plus" "$@"
