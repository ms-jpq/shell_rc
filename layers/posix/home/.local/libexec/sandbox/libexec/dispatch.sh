#!/usr/bin/env -S -- bash -Eeuo pipefail -O inherit_errexit -O dotglob -O nullglob -O extglob -O failglob -O globstar

set -Eeuo pipefail
shopt -s inherit_errexit

ROOT="$(realpath -- "$0")"

case "$OSTYPE" in
darwin*)
  exec -- "${ROOT%/*}/sb-exec.sh" "$@"
  ;;
*)
  exec -- "${ROOT%/*}/bubble-wrap.sh" "$@"
  ;;
esac
