#!/usr/bin/env -S -- bash -Eeuo pipefail -O inherit_errexit -O dotglob -O nullglob -O extglob -O failglob -O globstar

set -o pipefail
shopt -s inherit_errexit

LOCAL="$1"
REMOTE="$2"

TMP="$(mktemp -d)"
HTML="$TMP/index.html"

GIT=(
  env -i
  -- git
  --no-optional-locks
  diff
  --no-index
  -- "$LOCAL" "$REMOTE"
)
DIFF=(
  diff2html
  --style side
  --input stdin
  --file "$HTML"
)
"${GIT[@]}" | "${DIFF[@]}" || true
open "$HTML"
