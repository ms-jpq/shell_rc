#!/usr/bin/env -S -- bash -Eeuo pipefail -O inherit_errexit -O dotglob -O nullglob -O extglob -O failglob -O globstar

set -Eeuo pipefail
shopt -s inherit_errexit

COLUMNS=${COLUMNS:-"$(stty size < /dev/tty | cut -d ' ' -f 2)"}
MAX=128

C="$COLUMNS"
if ((C > MAX)); then
  C=$((MAX))
fi

PANDOC=(
  pandoc
  --reference-links
  --reference-location block
  --eol lf
  --read html-native_divs-native_spans
  --write markdown
  --lua-filter "${0%/*}/../libexec/html-filter.lua"
  --columns $((C - 4))
)

"${PANDOC[@]}" | sed -E -e 's#(data:image/[^;]+;).*$#\1#g'
