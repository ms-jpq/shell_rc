#!/usr/bin/env -S -- bash -Eeuo pipefail -O inherit_errexit -O dotglob -O nullglob -O extglob -O failglob -O globstar

set -o pipefail
shopt -s inherit_errexit

BIN=("$(dirname -- "$0")/../lib/haskell-language-server-wrapper/bin")
PATH="${BIN[*]}:$PATH"

exec -- "${BIN[*]}/haskell-language-server-wrapper" "$@"
