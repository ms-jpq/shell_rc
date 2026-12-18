#!/usr/bin/env -S -- bash -Eeuo pipefail -O inherit_errexit -O dotglob -O nullglob -O extglob -O failglob -O globstar

set -Eeuo pipefail
shopt -s inherit_errexit

SNI="$1"
shift

printf -v PROXY -- '%q ' exec openssl s_client -quiet -connect '%h:%p' -servername "$SNI"
exec -- ssh -o ProxyCommand="$PROXY" "$@"
