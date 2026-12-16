#!/usr/bin/env -S -- bash -Eeuo pipefail -O inherit_errexit -O dotglob -O nullglob -O extglob -O failglob -O globstar

set -o pipefail
shopt -s inherit_errexit

OUT="$1"
SNIPS="$2"

SELF="${0%/*}"
HOME_LAYER=./layers/posix/home
DARWIN_LAYER=./layers/darwin/home
CONFIG="$OUT/config"
LOCAL="$OUT/local"
STUB="$OUT/layers/posix/home"
CACHE="$OUT/cache"
rm -fr -- "$OUT"
mkdir -p -- "$CACHE" "$CONFIG" "$LOCAL" "$STUB"

CP=(cp -a -f --)
COPIES=(
  "$HOME_LAYER/.config/." "$CONFIG/"
  "$DARWIN_LAYER/.config/hammerspoon" "$CONFIG/"
  "$HOME_LAYER/.zshenv" "$OUT/zshenv"
  "$SELF/link.sh" "$OUT/"
  ./libexec/zsh.sh "$OUT/"
  ./zsh "$OUT/zsh"
)

for ((I = 0; I < ${#COPIES[@]}; I += 2)); do
  "${CP[@]}" "${COPIES[I]}" "${COPIES[I + 1]}"
done

SNIPS_OUT="$CACHE/helix-rt/nvim/pack/local/opt/snips"
mkdir -p -- "$SNIPS_OUT"
rsync --archive --no-perms --executability --exclude='.git' -- "$SNIPS/" "$SNIPS_OUT/"

COPIES=(
  bin
  lbin
  libexec
  lprofile.d
)
for NAME in "${COPIES[@]}"; do
  "${CP[@]}" "$HOME_LAYER/.local/$NAME" "$LOCAL/$NAME"
done

ln -sTnf -- /dev/null "$STUB/.zshenv"

BIN="$OUT/bin-link" "$CONFIG/helix/install/bin-link.sh"

rm -fr -- "$CONFIG/tmux/sessions" "$CONFIG/nvim/test.lua" "$CONFIG/nvim/tests"
