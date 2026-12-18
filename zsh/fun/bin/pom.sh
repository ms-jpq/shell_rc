#!/usr/bin/env -S -- bash -Eeuo pipefail -O inherit_errexit -O dotglob -O nullglob -O extglob -O failglob -O globstar

set -Eeuo pipefail
shopt -s inherit_errexit

while (($#)); do
  case "$1" in
  -f | --font)
    FONT="$2"
    shift -- 2
    ;;
  --)
    shift -- 1
    break
    ;;
  *)
    break
    ;;
  esac
done

TTL_M="$1"
TTL_S="${2:-0}"

NOW="${EPOCHREALTIME%%.*}"
END=$((TTL_M * 60 + TTL_S + NOW))

# Legible fonts
_=(
  big
  doom
  epic
  larry3d
  nancyj
  ogre
  pawp
  puffy
  rounded
  starwars
  tinker-toy
)

export -- TERM=xterm-256color

if [[ -z ${FONT:-} ]]; then
  FONTS=("$(figlet -I 2)"/**.flf)
  FONT="$(printf -- '%s\0' "${FONTS[@]}" | fzf --read0)"
fi
CLS="$(clear)"

colour() {
  if command -v -- gay &> /dev/null; then
    gay
  else
    tee
  fi
}

fig() {
  HR="$(~/.local/libexec/hr.sh)"

  FIG="$HR$(figlet -c -w "$COLS" -f "$FONT" -- "$*")"
  readarray -t -- L <<< "$FIG"
  LS="${#L[@]}"

  P=$(((LINES - LS - 1) / 2))

  PAD=()
  for ((i = 0; i < P; i++)); do
    PAD+=($'\n')
  done

  CLS_LINE="$CLS$(printf -- '%s\n%s' "${PAD[*]}$FIG" "$HR" | colour)"
  printf -- '%s' "$CLS_LINE"
}

while true; do
  NOW="${EPOCHREALTIME%%.*}"
  if ((NOW <= END)); then
    REMAINING=$((END - NOW))
    TIME="$(printf -- '%02d:%02d' "$((REMAINING / 60))" "$((REMAINING % 60))")"
    LINES="$(tput -- lines)"
    COLS="$(tput -- cols)"
    fig "$TIME"
    sleep -- 1
  else
    break
  fi
done

while true; do
  fig "EOF"
  case "$OSTYPE" in
  darwin*)
    MESSAGE="$(fortune | tr -- '\n' ' ' | sed -E -e 's/[[:space:]]+/ /g')"
    ~/.local/libexec/notify/osc99.sh '⮕⮕⮕' "$MESSAGE"
    ;;
  *)
    set -x
    ;;
  esac
  sleep -- 1
done
