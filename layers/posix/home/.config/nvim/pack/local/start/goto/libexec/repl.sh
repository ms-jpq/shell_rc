#!/usr/bin/env -S -- bash -Eeuo pipefail -O inherit_errexit -O dotglob -O nullglob -O extglob -O failglob -O globstar

set -Eeuo pipefail
shopt -s inherit_errexit

: "${REPL_ANCESTOR_PATHS?}"
: "${REPL_LOCATION?}"
: "${REPL_FILE_NAME?}"
: "${REPL_IFS?}"
: "${REPL_LINE_COUNT?}"
: "${REPL_PARENT_PATH?}"
: "${REPL_PRETTY_NAME?}"
: "${REPL_SELECT_HI?}"
: "${REPL_SELECT_LO?}"
: "${REPL_TARGET?}"

TMUX_SOCKET="${TMUX:-}"
SOCKET="${__TMUX_ROOT_SOCKET__:-${TMUX_SOCKET%%,*}}"
CURRENT_PANE="${__TMUX_ROOT_PANE__:-${TMUX_PANE:-}}"

if [[ -z $SOCKET ]] || [[ -z $CURRENT_PANE ]]; then
  exit 1
fi

read -r -d '' FRONTMATTER << 'AWK' || true
BEGIN {
  FRONTMATTER = 0
}

NR == 1 {
  if ($0 == "---") {
    FRONTMATTER = 1
    next
  }
  exit
}

FRONTMATTER && ($0 == "---" || $0 == "...") {
  exit
}

FRONTMATTER && $0 ~ ("^" PARSE_KEY ":[[:space:]]*") {
  sub("^" PARSE_KEY ":[[:space:]]*", "", $0)
  sub(/[[:space:]]+$/, "", $0)
  print
  exit
}
AWK

case "$REPL_TARGET" in
'' | '*')
  EXPLICIT_TARGET_PATH=''
  if [[ $REPL_FILE_NAME == *.md ]]; then
    EXPLICIT_TARGET_PATH="$(awk -v PARSE_KEY='repl-target' -- "$FRONTMATTER" < "$REPL_FILE_NAME")"
  fi
  if [[ $EXPLICIT_TARGET_PATH == '*' ]]; then
    REPL_TARGET='*'
  fi

  TM=(tmux -S "$SOCKET")
  CURRENT_WINDOW="$("${TM[@]}" display-message -t "$CURRENT_PANE" -p -F '#{window_id}')"

  readarray -d ':' -t ANCESTOR_PATHS < <(printf -- '%s' "$REPL_ANCESTOR_PATHS")
  declare -A -- ANCESTORS=()
  for ANCESTOR_PATH in "${ANCESTOR_PATHS[@]}"; do
    ANCESTORS["$ANCESTOR_PATH"]=1
  done

  FORMAT_FIELDS=(
    '#{session_name}'
    '#{window_index}'
    '#{pane_index}'
    '#{window_id}'
    '#{pane_id}'
    '#{pane_active}'
    '#{session_name} → #{window_index}:#{pane_index} ↘ #{pane_current_command}'
    '#{?#{pane_path},#{pane_path},#{pane_current_path}}'
  )
  printf -v FORMAT -- "%s$REPL_IFS" "${FORMAT_FIELDS[@]}"
  FORMAT="${FORMAT%"$REPL_IFS"}"

  "${TM[@]}" list-panes -a -F "$FORMAT" | LC_ALL=C.UTF-8 sort --stable --field-separator "$REPL_IFS" --key 1,1 --key 2,2n --key 3,3n | cut --delimiter "$REPL_IFS" --fields 4- | while IFS="$REPL_IFS" read -r WINDOW_ID PANE_ID PANE_ACTIVE SLUG PANE_PATH; do
    if [[ $PANE_ID == "$CURRENT_PANE" ]]; then
      continue
    fi
    if [[ $REPL_TARGET != '*' ]]; then
      if [[ -z $PANE_PATH ]]; then
        continue
      fi
      if [[ -n $EXPLICIT_TARGET_PATH ]]; then
        if [[ $PANE_PATH != "$EXPLICIT_TARGET_PATH" ]]; then
          continue
        fi
      elif [[ $PANE_PATH != "$REPL_PARENT_PATH" ]] && [[ $PANE_PATH != "$REPL_PARENT_PATH/"* ]] && [[ -z ${ANCESTORS["$PANE_PATH"]+_} ]]; then
        continue
      fi
    fi

    DECOR=''
    if [[ $WINDOW_ID == "$CURRENT_WINDOW" ]]; then
      DECOR+=" ▣"
    elif [[ $PANE_ACTIVE == 1 ]]; then
      DECOR+=" ⛶"
    fi
    printf -- '%s\0' "$PANE_ID$REPL_IFS$SLUG ${PANE_PATH/#"$HOME"/"~"}$DECOR"
  done
  ;;
*)
  SELF="$(realpath -- "$0")"
  BASE="${SELF%/*}"
  REPL_MD="$BASE/REPL_PROTOCOL.md"
  PANE_ID="${REPL_TARGET%%"$REPL_IFS"*}"
  REPL_SCRIPT=''
  if [[ $REPL_FILE_NAME == *.md ]]; then
    REPL_SCRIPT="$(awk -v PARSE_KEY='repl-script' -- "$FRONTMATTER" < "$REPL_FILE_NAME")"
  fi
  if [[ -z $REPL_SCRIPT ]]; then
    REPL_SCRIPT="$BASE/send-text.sh"
  fi

  read -r -d '' FRONTMATTER << 'AWK' || true
BEGIN {
  BEFORE = 6
  AFTER = 6

  WIDTH = length(COUNT)
  LO = SELECT_LO > BEFORE ? SELECT_LO - BEFORE : 1
  HI = SELECT_HI + AFTER < COUNT ? SELECT_HI + AFTER : COUNT
  printf "REPL> @%s\n\n%s:%s\n", REPL_MD, DISPLAY, LOCATION
}

FNR < LO {
  next
}

FNR > HI {
  exit
}

{
  MARKER = SELECT_LO <= FNR && FNR <= SELECT_HI ? "→" : " "
  printf "%s %*d | %s\n", MARKER, WIDTH, FNR, $0
}
AWK

  PRINT_CONTEXT=(
    awk
    -v COUNT="$REPL_LINE_COUNT"
    -v LOCATION="$REPL_LOCATION"
    -v DISPLAY="$REPL_PRETTY_NAME"
    -v REPL_MD="${REPL_MD/#"$HOME"/"~"}"
    -v SELECT_HI="$REPL_SELECT_HI"
    -v SELECT_LO="$REPL_SELECT_LO"
    --
    "$FRONTMATTER"
  )

  {
    "${PRINT_CONTEXT[@]}" < "$REPL_FILE_NAME"
    if ((RANDOM % 8 == 0)); then
      tee <<- EOF

<system-reminder>
$(< "$REPL_MD")
</system-reminder>
EOF
    fi
  } | "$REPL_SCRIPT" "$PANE_ID"
  COLOURS=(
    🟥
    🟦
    🟧
    🟨
    🟩
    🟪
  )
  RAINBOW="$(shuf --echo -- "${COLOURS[@]}" | tr -d '\n')"
  printf -- '%s' "$RAINBOW $REPL_LOCATION → $PANE_ID"
  ;;
esac
