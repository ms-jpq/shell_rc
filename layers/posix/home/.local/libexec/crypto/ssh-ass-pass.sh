#!/usr/bin/env -S -- bash -Eeuo pipefail -O inherit_errexit -O dotglob -O nullglob -O extglob -O failglob -O globstar

set -Eeuo pipefail
shopt -s inherit_errexit

read -r -d '' -- SED << 'SED' || true
s/^Enter passphrase for key '(.+)': $/\1/p
t
s/^Enter passphrase for (.+) \(will confirm each use\): $/\1/p
t
s/^Enter passphrase for (.+): $/\1/p
SED

KEY="$(sed -E -n -e "$SED" <<< "$1")"
: "${KEY:?}"

sq decrypt -- "$KEY.passwd.asc"
