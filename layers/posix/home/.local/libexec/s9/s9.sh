#!/usr/bin/env -S -- bash -Eeuo pipefail -O inherit_errexit -O dotglob -O nullglob -O extglob -O failglob -O globstar

set -Eeuo pipefail
shopt -s inherit_errexit
shopt -u failglob

SELF="$(realpath -- "$0")"
PREP="${SELF%/*}/s3-prep.sh"
SYNC=("${SELF%/*}/rsync.sh" s3)
BUCKET='s3://kfc-home'

export -- AWS_REGION='ca-west-1'
export -- AWS_SHARED_CREDENTIALS_FILE="$HOME/.config/aws/credentials"

case "${1:-}" in
'' | s3 | ls)
  exec -- s5cmd ls --humanize -- "$BUCKET/*"
  ;;
rmfr)
  read -r -p '>>> (yes/no)?' -- DIE
  if [[ $DIE == 'yes' ]]; then
    exec -- s5cmd rm --all-versions -- "$BUCKET/*"
  fi
  exit 130
  ;;
push | pull)
  ;;
*)
  set -x
  exit 2
  ;;
esac

umask 077
TMP="$(mktemp -d)"
trap 'rm -fr -- "$TMP" || exit 1' EXIT
BACKUP="$TMP/backup.gpg"
ENCRYPT=(sq --batch --quiet encrypt --binary --for-self --signer-self)

read -r -d '' -- KEY_CERTS <<- 'AWK' || true
	/^ - [[:xdigit:]]+$/ { print "--cert=" $2 }
AWK

FILES=(
  ~/.config/aerc/accounts.conf
  ~/.config/git/config
  ~/.gnupg/sshcontrol
  ~/.local/secrets
  ~/.ssh/!(known_hosts|agent)
)

if [[ $1 == push ]]; then
  "$PREP" push "$TMP" "${FILES[@]}"

  OPTS=(--delete)
  BW='bitwarden.json.gpg'
  if command -v -- bw > /dev/null; then
    bw export --format json --raw | "${ENCRYPT[@]}" --output "$TMP/$BW"
  else
    OPTS+=(--exclude "$BW")
  fi

  KEYS="$(sq --batch key list | awk -- "$KEY_CERTS")"
  readarray -t CERTS <<< "$KEYS"
  sq --batch key export "${CERTS[@]}" | "${ENCRYPT[@]}" --output "$BACKUP"

  "${SYNC[@]}" "$TMP/" / "$BUCKET" "${OPTS[@]}"
else
  s5cmd cp -- "$BUCKET/*" "$TMP/"
  "$PREP" pull "$TMP"

  sq --batch --quiet decrypt "$BACKUP" | sq --batch key import
fi
