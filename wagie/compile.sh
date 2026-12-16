#!/usr/bin/env -S -- bash -Eeuo pipefail -O inherit_errexit -O dotglob -O nullglob -O extglob -O failglob -O globstar

set -o pipefail
shopt -s inherit_errexit

OUT="$(realpath -ms -- "$1")"
VAR="$(realpath -- "$2")"
SELF="$(realpath -- "${0%/*}")"
cd -- "$SELF/.."
HOME_LAYER=./layers/posix/home
NIX_LAYER=./layers/nix/home
DARWIN_LAYER=./layers/darwin/home
CONFIG="$OUT/config"
LOCAL="$OUT/local"
STUB="$OUT/layers/posix/home"
rm -fr -- "$OUT"
mkdir -p -- "$CONFIG" "$LOCAL" "$STUB" "$OUT/config.d" "$OUT/local.d"

CP=(cp -a -f --)
COPIES=(
  "$HOME_LAYER/.config/." "$CONFIG/"
  "$NIX_LAYER/.config/." "$CONFIG/"
  "$NIX_LAYER/.local/." "$LOCAL/"
  "$DARWIN_LAYER/.config/hammerspoon" "$CONFIG/"
  "$HOME_LAYER/.zshenv" "$OUT/zshenv"
  "$SELF/link.sh" "$OUT/"
  ./libexec/zsh.sh "$OUT/"
  ./zsh "$OUT/zsh"
)

for ((I = 0; I < ${#COPIES[@]}; I += 2)); do
  "${CP[@]}" "${COPIES[I]}" "${COPIES[I + 1]}"
done

SNIPS_OUT="$CONFIG/snips"
mkdir -p -- "$SNIPS_OUT"
tar -C "$VAR/snips" --exclude=.git -cf - . | tar -C "$SNIPS_OUT" -xf -

NVIM="$CONFIG/nvim"
HELIX="$CONFIG/helix"
"${CP[@]}" "$VAR/coq_nvim/lua/coq" "$NVIM/lua/coq"
"${CP[@]}" "$VAR/coq.thirdparty/lua/coq_3p" "$NVIM/lua/coq_3p"

./libexec/kitty.sh > "$CONFIG/kitty/conf.d/colours.conf"
yq -p toml -o json '.' < "$VAR/helix/languages.toml" | jq --exit-status --from-file "$HELIX/libexec/languages.jq" --slurpfile user "$HELIX/languages.json" | yq -p json -o toml '.' > "$HELIX/languages.toml"
yq -p yaml -o json '.' < "$NVIM/lsp.yml" > "$NVIM/apriori/lsp.json"
"$NVIM/libexec/language-map.jq" --slurpfile lmap "$NVIM/language-map.json" < "$HELIX/languages.json" > "$NVIM/apriori/fmt.json"
if command -v -- nvim > /dev/null; then
  "$NVIM/libexec/ft_map.lua"
else
  printf -- '%s' '{}'
fi > "$NVIM/apriori/mappings.json"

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

INITD="$HOME_LAYER/.local/opt/initd"
mkdir -p -- "$LOCAL/opt/initd"
"${CP[@]}" "$INITD/bin-src" "$LOCAL/opt/initd/"
"$INITD/libexec/bin-link.sh" "$LOCAL/opt/initd/bin-src" "$LOCAL/bin"

rm -fr -- "$CONFIG/tmux/sessions" "$CONFIG/nvim/test.lua" "$CONFIG/nvim/tests"
