#!/usr/bin/env -S -- bash -Eeuo pipefail -O inherit_errexit -O dotglob -O nullglob -O extglob -O failglob -O globstar

set -Eeuo pipefail
shopt -s inherit_errexit

LIBEXEC="${0%/*}"
CFG="$LIBEXEC/.."
APRIORI="$CFG/apriori"

FILEPATH="$1"
EXT=".${FILEPATH##*.}"

read -r -d '' -- JQ <<- 'JQ' || true
(.[$ext] // empty) as $ft | ($fmt[0][$ft] // empty) | [.command] + (.args // []) | map(gsub("%{buffer_name}"; $fp)) | @sh
JQ

if CMD="$(jq -e --raw-output --slurpfile fmt "$APRIORI/fmt.json" --arg ext "$EXT" --arg fp "$FILEPATH" -- "$JQ" "$APRIORI/mappings.json")"; then
  declare -a -- ARGV=()
  eval -- "ARGV=($CMD)"

  if ((${#ARGV[@]})) && command -v -- "${ARGV[0]}" > /dev/null; then
    exec -- "${ARGV[@]}"
  fi
fi

exec -- "$LIBEXEC/fmt.sed"
