#!/usr/bin/env -S -- bash -Eeuo pipefail -O inherit_errexit -O dotglob -O nullglob -O extglob -O failglob -O globstar

set -Eeuo pipefail
shopt -s inherit_errexit

hash -- curl jq

# shellcheck disable=SC1091
source -- /etc/os-release
: "${VERSION_CODENAME?}"

PPA="$1"

DIST="${PPA%%/*}"
NAME="${PPA##*/}"

FS_NAME="ppa_${DIST}_$NAME"
KEY_FILE="/etc/apt/trusted.gpg.d/$FS_NAME.asc"
SOURCE_FILE="/etc/apt/sources.list.d/$FS_NAME.list"

CURL=(
  curl
  --fail
  --location
  --no-progress-meter
  --remove-on-error
)

URI="https://api.launchpad.net/1.0/~$DIST/+archive/$NAME"
JSON="$("${CURL[@]}" -- "$URI")"
FINGER_PRINT="$(jq --exit-status --raw-output '.signing_key_fingerprint' <<< "$JSON")"
URI="https://keyserver.ubuntu.com/pks/lookup?op=get&search=0x$FINGER_PRINT"
"${CURL[@]}" --output "$KEY_FILE" -- "$URI"

tee -- "$SOURCE_FILE" <<- EOF
deb http://ppa.launchpad.net/$DIST/$NAME/ubuntu $VERSION_CODENAME main
EOF
