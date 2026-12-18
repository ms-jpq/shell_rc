#!/usr/bin/env -S -- bash -Eeuo pipefail -O inherit_errexit -O dotglob -O nullglob -O extglob -O failglob -O globstar

set -Eeuo pipefail
shopt -s inherit_errexit

SAVE_CURSOR="$(tput -- sc)"
RESTORE_CURSOR="$(tput -- rc)"

RESET=(
  "$SAVE_CURSOR"
  $'\033[>4m'    # Extended keyboard
  $'\033[?69l'   # Horizontal margins
  $'\033[?1000l' # Mouse clicks
  $'\033[?1002l' # Mouse dragging
  $'\033[?1003l' # Mouse motion
  $'\033[?1004l' # Focus events
  $'\033[?1005l' # UTF-8 mouse encoding
  $'\033[?1006l' # SGR mouse encoding
  $'\033[?1015l' # URXVT mouse encoding
  $'\033[?1016l' # Mouse pixel coordinates
  $'\033[?2004l' # Bracketed paste
  $'\033[r'      # Vertical margins
  "$RESTORE_CURSOR"
)

reset -I -Q
tput -S << 'EOF'
cnorm
sgr0
rmacs
rmkx
smam
EOF

if [[ -t 2 ]]; then
  IFS=''
  printf -- '%s' "${RESET[*]}" >&2
fi
