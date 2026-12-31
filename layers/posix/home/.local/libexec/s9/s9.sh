#!/usr/bin/env -S -- bash -Eeuo pipefail -O inherit_errexit -O dotglob -O nullglob -O extglob -O failglob -O globstar

set -Eeuo pipefail
shopt -s inherit_errexit
shopt -u failglob

ACTION="${1:-ls}"
SELF="$(realpath -- "$0")"

PREP="${SELF%/*}/s3-prep.sh"
SYNC=("${SELF%/*}/rsync.sh" s3)

export -- AWS_SHARED_CREDENTIALS_FILE="$HOME/.config/aws/credentials"
BUCKET='s3://kfc-home'

umask 077
case "$ACTION" in
s3 | ls)
  exec -- s5cmd ls --humanize -- "$BUCKET/*"
  ;;
rmfr)
  read -r -p '>>> (yes/no)?' -- DIE
  if [[ $DIE == 'yes' ]]; then
    exec -- s5cmd rm --all-versions -- "$BUCKET/*"
  fi
  exit 130
  ;;
backup)
  TMP="$(mktemp -d)"
  ;;
restore)
  case "$#:${2:-}" in
  1:)
    TMP="$(mktemp -d "$PWD/s9.XXXXXXXXXX")"
    ;;
  3:--target)
    TARGET="$(realpath -- "$3")"
    exec -- "$PREP" install "$TARGET"
    ;;
  *)
    printf -- 'Usage: s9 restore [--target DIR]\n' >&2
    exit 2
    ;;
  esac
  ;;
push)
  printf -- 'Push is not implemented yet.\n' >&2
  exit 2
  ;;
*)
  set -x
  exit 2
  ;;
esac

trap 'rm -fr -- "$TMP" || exit 1' EXIT

if [[ $ACTION == restore ]]; then
  s5cmd cp -- "$BUCKET/*" "$TMP/" >&2
  "$PREP" restore "$TMP"
  trap - EXIT
  printf -- '%s\n' "$TMP"
  exit
fi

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

"$PREP" "$ACTION" "$TMP" "${FILES[@]}"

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
