#!/usr/bin/env -S -- bash -Eeuo pipefail -O inherit_errexit -O dotglob -O nullglob -O extglob -O failglob -O globstar

set -Eeuo pipefail
shopt -s inherit_errexit

PORT="${1:-8888}"
ADDR="${2:-127.0.0.1}"
TXT="${3:-${TXT:-/dev/null}}"
COMMENT="${4:-${COMMENT:-^#}}"

if [[ -t 0 ]]; then
  export -- TXT COMMENT
  printf -- '%q ' curl -- "http://$ADDR":"$PORT"
  printf -- '\n'
  printf -- '%s%s\n' "body comment: " "${COMMENT@Q}"
  exec -- socat TCP-LISTEN:"$PORT,bind=$ADDR",reuseaddr,fork EXEC:"$0" 2>&1
fi

TX='>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>'
RX='<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<'
EF='.....................................................................'

{
  NOW="$(date -- '+%H:%M:%S')"
  printf -- '%s\n' "$RX" "$NOW" "$RX"

  BYTES=0
  while read -r LINE; do
    LINE="${LINE%$'\r'}"
    printf -- '%s\n' "$LINE"
    if [[ -z $LINE ]]; then
      break
    fi

    LHS="${LINE%%:*}"
    case "${LHS,,}" in
    content-length)
      BYTES="${LINE##*: }"
      ;;
    *) ;;
    esac
  done
  head -c "$BYTES"
  if ((BYTES)); then
    printf -- '\n'
  fi
  printf -- '%s\n' "$TX"
} | cat -v >&2

read -r -d '' -- AWK <<- 'AWK' || true
BEGIN { CMT="^#" }
/^$/ { CMT=COMMENT }
$0 !~ CMT { print $0 }
AWK

awk -v "COMMENT=$COMMENT" "$AWK" < "$TXT" | tee -- /dev/stderr
printf -- '%s\n' "$EF" >&2
