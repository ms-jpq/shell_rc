#!/usr/bin/env -S -- bash -Eeuo pipefail -O inherit_errexit -O dotglob -O nullglob -O extglob -O failglob -O globstar

set -Eeuo pipefail
shopt -s inherit_errexit
shopt -u failglob

STATE="$HOME/.local/state/notify-mails"

if [[ -n ${RECURSION:-} ]]; then
  MAIL="$1"
  ID="$(b3sum --no-names --length 16 -- "$MAIL")"
  SID="$STATE/$ID"
  find "$STATE" -type f -mtime +7 -delete

  if ! (
    set -C
    true > "$SID"
  ) 2> /dev/null; then
    exit
  fi

  FROM="$(mhdr -d -h from -- "$MAIL")"
  SUBJECT="$(mhdr -d -h subject -- "$MAIL")"

  ARGV=(
    ~/.local/libexec/notify/dispatch.sh
    --sound ping
    --
    "📮↘  $FROM" "$SUBJECT"
  )
  "${ARGV[@]}"

  exit
fi

CHANNEL="$1"
LABEL="mnotify.$CHANNEL"
shift -- 1

{
  if [[ -f "$STATE/$CHANNEL.silent" ]]; then
    exit
  fi
  RECURSION=1 find "$@" -maxdepth 1 -type f -exec ~/.local/libexec/maildir/launched.sh '{}' ';'
} 2>&1 | logger -t "$LABEL"
