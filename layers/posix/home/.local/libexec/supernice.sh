#!/usr/bin/env -S -- bash -Eeuo pipefail -O inherit_errexit -O dotglob -O nullglob -O extglob -O failglob -O globstar

set -Eeuo pipefail
shopt -s inherit_errexit

IO=()
OOM=()
case "$OSTYPE" in
darwin*)
  IO=(taskpolicy -d throttle --)
  ;;
linux*)
  IO=(ionice --class idle --)
  OOM=(choom --adjust 1000 --)
  ;;
msys | cygwin) ;;
*)
  set -x
  exit 2
  ;;
esac

exec -- nice -n 19 -- "${IO[@]}" "${OOM[@]}" "$@"
