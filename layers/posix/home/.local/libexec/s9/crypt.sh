#!/usr/bin/env -S -- bash -Eeuo pipefail -O inherit_errexit -O dotglob -O nullglob -O extglob -O failglob -O globstar

set -Eeuo pipefail
shopt -s inherit_errexit

if [[ ${RECUR:-} != 1 ]]; then
  umask 077
  RECUR=1 exec -- xargs -r -0 -n 1 -P 8 -- "$0" "$@"
fi

ACTION="$1"
SRC="${2%/}"
DST="${3%/}"
FILE="$4"

if ! [[ -f $FILE ]]; then
  exit 0
fi

REL="${FILE#"$SRC/"}"
OUT="$DST/$REL"
mkdir -p -- "${OUT%/*}"

READ=(cat)
if [[ $ACTION == encrypt ]] && [[ $FILE == "$HOME/.local/secrets/"* ]]; then
  READ=(sudo -n -- cat)
fi

case "$ACTION:$FILE" in
encrypt:*.asc)
  exec -- "${READ[@]}" -- "$FILE" > "$OUT"
  ;;
encrypt:*)
  CMD=(sq --batch --quiet encrypt --for-self --signer-self)
  OUT="$OUT.asc"
  ;;
decrypt:*)
  CMD=(sq --batch --quiet decrypt)
  OUT="${OUT%.asc}"
  ;;
*)
  set -x
  exit 2
  ;;
esac

"${READ[@]}" -- "$FILE" | "${CMD[@]}" --output "$OUT"
