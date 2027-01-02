#!/usr/bin/env -S -- bash -Eeuo pipefail -O inherit_errexit -O dotglob -O nullglob -O extglob -O failglob -O globstar

set -Eeuo pipefail
shopt -s inherit_errexit
shopt -u failglob

ACTION="$1"
shift -- 1

SELF="$(realpath -- "$0")"
SELF=${SELF%/*}
CRYPT="$SELF/crypt.sh"
VAULT="$HOME/.local/vault"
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
    exec -- sudo -- "$0" "$ACTION" "$VAULT"
  else
    VAULT="$1"
    chown -R -P -h root:wheel "$VAULT"
    find -P "$VAULT" -type f -exec chmod 0600 '{}' +
    exec -- find -P "$VAULT" -type d -exec chmod 0755 '{}' +
  fi
  ;;
rmfr)
  read -r -p '>>> (yes/no)?' -- DIE
  if [[ $DIE == 'yes' ]]; then
    exec -- s5cmd rm --all-versions -- "$BUCKET/*" | sort -k2,2 | column -t
  fi
  exit 130
  ;;
restore)
  DST="$(mktemp -d "$PWD/s9.restore.XXXXXXXXXX")"
  env -C "$DST" -- s5cmd cp -- "$BUCKET/*" ./ | sort -k2,2 | column -t
  printf -- '%s\n' "$DST"
  exit
  ;;
setup)
  exec -- "$SELF/setup.sh" "$@"
  ;;
exports)
  ENCRYPT=(sq --batch --quiet encrypt --for-self --signer-self)

  KEYS="$(sq --batch config get encrypt.for-self | awk -F '"' '{ print "--cert=" $2 }')"
  readarray -t CERTS <<< "$KEYS"

  TMP="$(sudo -- mktemp -d "$VAULT/.exports.XXXXXXXX")"
  trap 'sudo -- rm -fr -- "$TMP" || exit 1' EXIT

  bw export --format json --raw | "${ENCRYPT[@]}" -- /dev/stdin | sudo -- sponge "$TMP/$BW"
  sq key export "${CERTS[@]}" | sq --quiet encrypt --signer-self --with-password | sudo -- sponge "$TMP/sequoia.pgp.asc"

  set -x
  FILES=("$TMP"/{"$BW",sequoia.pgp.asc})
  sudo -- chmod 0600 "${FILES[@]}"
  exec -- sudo -- mv -f -- "${FILES[@]}" "$VAULT/"
  ;;
*)
  ;;
esac

TMP="$(mktemp -d)"
trap 'rm -fr -- "$TMP" || exit 1' EXIT

case "$ACTION" in
backup)
  OS=s3
  HOST="$BUCKET"
  DST=/

  sudo -v

  OPTS=(--delete)
  FILES=(
    "$VAULT"/**/!(.gitignore)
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
  OS=linux
  DST=./
  OPTS=()
  FILES=(
    ~/.local/opt/deepslop/.env
    ~/dev.localized/lab/.facts/!(terraform)/**/!(.gitignore)
  )
  for FILE in "${FILES[@]}"; do
    if [[ -f $FILE ]]; then
      install -D -m 0600 -- "$FILE" "$TMP/${FILE#"$HOME/"}"
    fi
  done
  ;;
*)
  set -x
  exit 2
  ;;
esac

cd -- "$TMP"
"$SELF/rsync.sh" "$OS" ./ "$DST" "$HOST" "${OPTS[@]}" | sort -k2,2 | column -t
