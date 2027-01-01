#!/usr/bin/env -S -- bash -Eeuo pipefail -O inherit_errexit -O dotglob -O nullglob -O extglob -O failglob -O globstar

set -Eeuo pipefail
shopt -s inherit_errexit
shopt -u failglob

ACTION="$1"
shift -- 1

SELF="$(realpath -- "$0")"
SELF=${SELF%/*}
CRYPT="$SELF/crypt.sh"
SECRETS="$HOME/.local/secrets"
BW='bitwarden.json.asc'

export -- AWS_SHARED_CREDENTIALS_FILE="$HOME/.config/aws/credentials"
BUCKET='s3://kfc-home'

umask 077

case "$ACTION" in
ls)
  exec -- s5cmd ls --humanize -- "$BUCKET/*"
  ;;
lock)
  if ((EUID)); then
    exec -- sudo -- "$0" "$ACTION" "$SECRETS"
  else
    SECRETS="$1"
    chown -R -P -h root:wheel "$SECRETS"
    find -P "$SECRETS" -type f -exec chmod 0600 '{}' +
    exec -- find -P "$SECRETS" -type d -exec chmod 0755 '{}' +
  fi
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
  env -C "$DST" -- s5cmd cp -- "$BUCKET/*" ./ >&2
  printf -- '%s\n' "$DST"
  exit
  ;;
setup)
  exec -- "$SELF/setup.sh" "$@"
  ;;
exports)
  ENCRYPT=(sq --batch --quiet encrypt --for-self --signer-self)

  read -r -d '' -- KEY_CERTS << 'AWK' || true
/^ - [[:xdigit:]]+$/ { print "--cert=" $2 }
AWK
  KEYS="$(sq --batch key list | awk -- "$KEY_CERTS")"
  readarray -t CERTS <<< "$KEYS"

  TMP="$(sudo -- mktemp -d "$SECRETS/.exports.XXXXXXXX")"
  trap 'sudo -- rm -fr -- "$TMP" || exit 1' EXIT

  bw export --format json --raw | "${ENCRYPT[@]}" -- /dev/stdin | sudo -- sponge "$TMP/$BW"
  sq key export "${CERTS[@]}" | sq packet dearmor | sudo -- sponge "$TMP/backup.pgp"

  FILES=("$TMP"/{"$BW",backup.pgp})
  sudo -- chmod 0600 "${FILES[@]}"
  sudo -- mv -f -- "${FILES[@]}" "$SECRETS/"
  exit
  ;;
*)
  ;;
esac

TMP="$(mktemp -d)"
trap 'rm -fr -- "$TMP" || exit 1' EXIT

OPTS=()
case "$ACTION" in
backup)
  OS=s3
  HOST="$BUCKET"
  DST=/
  OPTS=(--delete --exclude "$BW" --exclude ".local/secrets/$BW")

  sudo -v

  FILES=(
    "$SECRETS"/**/!(.gitignore)
    ~/.config/aerc/accounts.conf
    ~/.config/aws/*
    ~/.config/isyncrc
    ~/.config/rclone/rclone.conf
    ~/.gnupg/sshcontrol
    ~/.local/opt/deepslop/.env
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
    ~/.local/opt/deepslop/.env
    ~/dev.localized/lab/.facts/!(terraform)/**/!(.gitignore)
  )
  exit 2
  ;;
*)
  set -x
  exit 2
  ;;
esac

cd -- "$TMP"
"$SELF/rsync.sh" "$OS" ./ "$DST" "$HOST" "${OPTS[@]}"
