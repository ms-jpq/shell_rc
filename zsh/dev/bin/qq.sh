#!/usr/bin/env -S -- bash -Eeuo pipefail -O inherit_errexit -O dotglob -O nullglob -O extglob -O failglob -O globstar

set -Eeuo pipefail
shopt -s inherit_errexit

LIBEXEC="${0%/*}/../libexec"

case "$1" in
http)
  SH="$LIBEXEC/q-http.sh"
  shift -- 1
  ;;
graphql)
  SH="$LIBEXEC/q-graphql.sh"
  shift -- 1
  ;;
*)
  SH="$LIBEXEC/qq.sh"
  ;;
esac

exec -a "$SH" -- "$SH" "$@"
