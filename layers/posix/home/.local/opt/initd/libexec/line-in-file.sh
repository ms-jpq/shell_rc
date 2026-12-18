#!/usr/bin/env -S -- bash -Eeuo pipefail -O inherit_errexit -O dotglob -O nullglob -O extglob -O failglob -O globstar

set -Eeuo pipefail
shopt -s inherit_errexit

FILE="$1"
MATCH="$2"
LINE="${3:-$MATCH}"

read -r -d '' -- AWK <<- 'AWK' || true
BEGIN { SEEN = 0 }

{
  if ($0 == MATCH) { SEEN = 1 }

  print
}

END {
  if (!SEEN) { print LINE }
}
AWK

touch -- "$FILE"

NEW="$(awk -v MATCH="$MATCH" -v LINE="$LINE" "$AWK" "$FILE")"
printf -- '%s' "$NEW" > "$FILE"
