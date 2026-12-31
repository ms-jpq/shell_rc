#!/usr/bin/env -S -- bash -Eeuo pipefail -O inherit_errexit -O dotglob -O nullglob -O extglob -O failglob -O globstar

set -Eeuo pipefail
shopt -s inherit_errexit
shopt -u failglob

ACTION="$1"
TMP="$2"
REMOTES="$TMP/git-remotes.txt"
DEV="$HOME/dev.localized"
shift -- 2

ENCRYPT=(sq --batch --quiet encrypt --binary --for-self --signer-self)
DECRYPT=(sq --batch --quiet decrypt)

case "$ACTION" in
backup)
  for F in "$@"; do
    # shellcheck disable=SC2088
    REL="~/${F#"$HOME"}"
    NAME="$TMP/$REL"
    mkdir -p -- "${NAME%/*}"
    cp -R -- "$F" "$NAME"
    printf -- '%s\n' "$F" >&2
  done
  for F in "$DEV"/*/.git/; do
    F="${F%/*}"
    GIT="${F%/*}"
    if REMOTE="$(git -C "$F" remote | xargs -r -L 1 -- git -C "$F" remote get-url)"; then
      NAME="${GIT#"$DEV/"}"
      printf -- '%s\0' "$NAME#$REMOTE"
    fi
  done > "$REMOTES"

  find "$TMP" -type l -delete
  find "$TMP" -type f -name '.gitignore' -delete
  for F in "$TMP"/**/*; do
    if [[ -f $F ]]; then
      "${ENCRYPT[@]}" --output "$F.gpg" "$F"
      rm -- "$F"
    fi
  done
  ;;
restore)
  for F in "$TMP"/**/*.gpg; do
    "${DECRYPT[@]}" --output "${F%.gpg}" "$F"
    rm -- "$F"
  done
  ;;
install)
  REL="$TMP/~"
  readarray -t -d '' -- LINES < "$REMOTES"
  sq --batch key import < "$TMP/backup"

  for F in "$REL"/**/*; do
    NAME="$HOME${F#"$REL"}"
    if [[ -d $F ]]; then
      mkdir -v -p -- "$NAME" >&2
    else
      mkdir -v -p -- "${NAME%/*}" >&2
      install -m 600 -- "$F" "$NAME"
      printf -- '%s\n' "$NAME" >&2
    fi
  done

  for LINE in "${LINES[@]}"; do
    NAME="$DEV/${LINE%%#*}"
    URL="${LINE#*#}"
    if ! [[ -d $NAME ]]; then
      printf -- '%s\0' "$URL" "$NAME"
    fi
  done | xargs -r -0 -n 2 -P 0 -- git clone --recurse-submodules --
  ;;
*)
  set -x
  exit 1
  ;;
esac
