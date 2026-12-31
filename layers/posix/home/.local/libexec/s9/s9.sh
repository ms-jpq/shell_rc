#!/usr/bin/env -S -- bash -Eeuo pipefail -O inherit_errexit -O dotglob -O nullglob -O extglob -O failglob -O globstar

set -Eeuo pipefail
shopt -s inherit_errexit
shopt -u failglob

ACTION="$1"
shift -- 1

SELF="$(realpath -- "$0")"
SELF=${SELF%/*}
CRYPT="$SELF/crypt.sh"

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
  DST="$(mktemp -d "$PWD/s9.restore.XXXXXXXXXX")"
  s5cmd cp -- "$BUCKET/*" "$DST/" >&2
  printf -- '%s\n' "$DST"
  exit
  ;;
setup)
  exec -- "$SELF/setup.sh" "$@"
  ;;
*)
  ;;
esac

SECRETS="$HOME/.local/secrets"
ENCRYPT=(sq --batch --quiet encrypt --for-self --signer-self)
TMP="$(mktemp -d)"
trap 'rm -fr -- "$TMP" || exit 1' EXIT

OPTS=()
case "$ACTION" in
backup)
  OS=s3
  HOST="$BUCKET"
  DST=/
  OPTS=(--delete)

  bw export --format json --raw | "${ENCRYPT[@]}" --overwrite --output "$SECRETS/bitwarden.json.asc" -- /dev/stdin

  FILES=(
    "$SECRETS"/**/!(.gitignore)
    ~/.config/aerc/accounts.conf
    ~/.config/aws/*
    ~/.config/isyncrc
    ~/.config/rclone/rclone.conf
    ~/.gnupg/sshcontrol
    ~/.local/share/ssh/*.conf
    ~/.netrc
    ~/.ssh/**/!(known_hosts|agent|.gitignore)
    ~/dev.localized/lab/.facts/**/!(.gitignore)
  )
  printf -- '%s\0' "${FILES[@]}" | "$CRYPT" encrypt "$HOME" "$TMP"
  ;;
push)
  HOST="$1"
  OS=nix
  FILES=(
  )
  exit 2
  ;;
*)
  set -x
  exit 2
  ;;
esac

"$SELF/rsync.sh" "$OS" "$TMP/" "$DST" "$HOST" "${OPTS[@]}"
