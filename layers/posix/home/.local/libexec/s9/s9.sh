#!/usr/bin/env -S -- bash -Eeuo pipefail -O inherit_errexit -O dotglob -O nullglob -O extglob -O failglob -O globstar

set -Eeuo pipefail
shopt -s inherit_errexit
shopt -u failglob

ACTION="${1:-ls}"
SELF="$(realpath -- "$0")"

CRYPT="${SELF%/*}/crypt.sh"
SYNC=("${SELF%/*}/rsync.sh" s3)

export -- AWS_SHARED_CREDENTIALS_FILE="$HOME/.config/aws/credentials"
BUCKET='s3://kfc-home'

umask 077
case "$ACTION" in
ls)
  exec -- s5cmd ls --humanize -- "$BUCKET/*"
  ;;
rmfr)
  read -r -p '>>> (yes/no)?' -- DIE
  if [[ $DIE == 'yes' ]]; then
    exec -- s5cmd rm --all-versions -- "$BUCKET/*"
  fi
  exit 130
  ;;
restore)
  TMP="$(mktemp -d "$PWD/s9.restore.XXXXXXXXXX")"
  s5cmd cp -- "$BUCKET/*" "$TMP/" >&2
  printf -- '%s\n' "$TMP"
  exit
  ;;
setup)
  exit 2
  ;;
backup)
  FILES=(
    ~/.config/aerc/accounts.conf
    ~/.config/git/config
    ~/.gnupg/sshcontrol
    ~/.local/secrets
    ~/.ssh/!(known_hosts|agent)
  )
  ;;
push)
  FILES=()
  ;;
*)
  set -x
  exit 2
  ;;
esac

TMP="$(mktemp -d)"
trap 'rm -fr -- "$TMP" || exit 1' EXIT

BACKUP="$TMP/backup.asc"
DEV="$HOME/dev.localized"
ENCRYPT=(sq --batch --quiet encrypt --for-self --signer-self)

read -r -d '' -- KEY_CERTS <<- 'AWK' || true
	/^ - [[:xdigit:]]+$/ { print "--cert=" $2 }
AWK

find "${FILES[@]}" -type f ! -name .gitignore -print0 | "$CRYPT" encrypt "$HOME" "$TMP"

for REPO in "$DEV"/*/.git/; do
  REPO="${REPO%/.git/}"
  if REMOTE="$(git -C "$REPO" remote | xargs -r -L 1 -- git -C "$REPO" remote get-url)"; then
    printf -- '%s\0' "${REPO##*/}#$REMOTE"
  fi
done | "${ENCRYPT[@]}" --output "$TMP/git-remotes.txt.asc"

OPTS=(--delete)
BW='bitwarden.json.asc'
if command -v -- bw > /dev/null; then
  bw export --format json --raw | "${ENCRYPT[@]}" --output "$TMP/$BW"
else
  OPTS+=(--exclude "$BW")
fi

KEYS="$(sq --batch key list | awk -- "$KEY_CERTS")"
readarray -t CERTS <<< "$KEYS"
sq --batch key export "${CERTS[@]}" | "${ENCRYPT[@]}" --output "$BACKUP"

"${SYNC[@]}" "$TMP/" / "$BUCKET" "${OPTS[@]}"
