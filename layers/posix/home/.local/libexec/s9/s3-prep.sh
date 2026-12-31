#!/usr/bin/env -S -- bash -Eeuo pipefail -O inherit_errexit -O dotglob -O nullglob -O extglob -O failglob -O globstar

set -Eeuo pipefail
shopt -s inherit_errexit
shopt -u failglob

TMP="$1"
REMOTES="$TMP/git-remotes.txt"
DEV="$HOME/dev.localized"
shift -- 1

ENCRYPT=(sq --batch --quiet encrypt --binary --for-self --signer-self)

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
