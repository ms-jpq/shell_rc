#!/usr/bin/env -S -- bash -Eeuo pipefail -O inherit_errexit -O dotglob -O nullglob -O extglob -O failglob -O globstar

set -Eeuo pipefail
shopt -s inherit_errexit

PID="$1"
PPS_ID="$2"
FALLBACK="$3"

ARGV=()

case "$OSTYPE" in
darwin*)
  if LINE="$(pgrep -lf -P "$PPS_ID")"; then
    CMD="${LINE#* }"
    readarray -t -d ' ' -- ARGV < <(printf -- '%s' "$CMD")

    # shellcheck disable=SC1003
    for A in "${ARGV[@]}"; do
      case "$A" in
      *^* | *'\'*)
        exit
        ;;
      *) ;;
      esac
    done
  fi
  ;;
linux*)
  if readarray -t -d ' ' -- CHILDREN < "/proc/$PPS_ID/task/$PPS_ID/children"; then
    if ((${#CHILDREN[@]} == 1)); then
      PS_ID="${CHILDREN[*]}"
      if readarray -t -d '' -- ARGV < "/proc/$PS_ID/cmdline"; then
        :
      fi
    fi
  fi
  ;;
*)
  exit 1
  ;;
esac

if ((${#ARGV[@]})); then
  AV="${ARGV[*]@Q}"
else
  AV="$FALLBACK"
fi

if "${0%/*}/whitelist.sh" "${ARGV[@]}"; then
  printf -- '%s\n' "$PID $AV"
fi
