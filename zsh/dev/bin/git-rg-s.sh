#!/usr/bin/env -S -- bash -Eeuo pipefail -O inherit_errexit -O dotglob -O nullglob -O extglob -O failglob -O globstar

set -Eeuo pipefail
shopt -s inherit_errexit

SEARCH=()
for RE in "$@"; do
  SEARCH+=(-G "$RE")
done

exec -- "${0%/*}/git-ls-c" --all-match "${SEARCH[@]}"
