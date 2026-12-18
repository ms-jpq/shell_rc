#!/usr/bin/env -S -- bash -Eeuo pipefail -O inherit_errexit -O dotglob -O nullglob -O extglob -O failglob -O globstar

set -Eeuo pipefail
shopt -s inherit_errexit
shopt -u failglob

SOUND=''
ID=''
while (($#)); do
  case "$1" in
  -s | --sound)
    SOUND="$2"
    shift -- 2
    ;;
  --sound=*)
    SOUND="${1#*=}"
    shift -- 1
    ;;
  -i | --id)
    ID="$2"
    shift -- 2
    ;;
  --id=*)
    ID="${1#*=}"
    shift -- 1
    ;;
  --)
    shift -- 1
    break
    ;;
  -*)
    set -x
    exit 2
    ;;
  *)
    break
    ;;
  esac
done

TITLE="$1"
BODY="${2-}"

BASE="${0%/*}"

ARGS=("$TITLE" "$BODY")
if [[ -n $SOUND ]]; then
  ARGS+=("$SOUND")
fi

SOCK=({"${TMPDIR:-/tmp}",/tmp}/kitty.*.sock)

case "$OSTYPE" in
darwin*)
  if hs -c 'return ""' 2> /dev/null; then
    HS_ARGS=("$TITLE" "$BODY" "$SOUND" "$ID")
    exec -- "$BASE/hammerspoon.lua" "${HS_ARGS[@]}"
  fi
  if ((${#SOCK[@]})); then
    exec -- "$BASE/kitten.sh" "${ARGS[@]}"
  fi
  for FD in 1 2; do
    if [[ -t $FD ]]; then
      exec -- "$BASE/osc99.sh" "${ARGS[@]}" >&"$FD"
    fi
  done
  exec -- "$BASE/osascript.cjs" "${ARGS[@]}"
  ;;
linux*)
  if ((${#SOCK[@]})); then
    exec -- "$BASE/kitten.sh" "${ARGS[@]}"
  fi
  set -x
  exit 2
  ;;
*)
  set -x
  exit 2
  ;;
esac
