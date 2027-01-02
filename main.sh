#!/usr/bin/env -S -- bash

set -Eeuo pipefail
shopt -s dotglob nullglob extglob globstar inherit_errexit

if [[ -z ${UNDER:-} ]]; then
  HOSTS=()
  while (($#)); do
    case "$1" in
    --)
      shift
      break
      ;;
    *)
      HOSTS+=("$1")
      shift
      ;;
    esac
  done

  make

  cd -- "$(dirname -- "$0")"
  printf -- '%s\0' "${HOSTS[@]}" | UNDER=1 xargs -r -0 -I % -P 0 -- "$0" % "$@"
  exit
fi

HOST_AND_PORT="$1"
shift -- 1

HOST="${HOST_AND_PORT%:*}"
if [[ $HOST_AND_PORT =~ :(.+)$ ]]; then
  PORT="${BASH_REMATCH[1]}"
else
  PORT=22
fi

BSH=(bash --norc --noprofile -Eeuo pipefail -O inherit_errexit -O dotglob -O nullglob -O extglob -O failglob -O globstar)
SSH_OPTS=(
  -o 'ClearAllForwardings=yes'
  -o 'ControlMaster=auto'
  -o "ControlPath=$PWD/var/%C"
  -o 'ControlPersist=60'
  -p $((PORT))
)

if [[ $HOST == 'localhost' ]]; then
  LOCAL=1
else
  LOCAL=0
fi

shell() {
  local -- sh
  if ((LOCAL)); then
    "$@"
  else
    sh="${*@Q}"
    if [[ $0 == *macos.sh ]]; then
      # shellcheck disable=SC2016
      sh='PATH="/nix/var/nix/profiles/default/bin:$PATH"'" $sh"
    elif [[ $0 == *win.sh ]] && [[ $sh == bash* ]]; then
      sh='"%PROGRAMFILES%\Git\usr\bin\"'"$sh"
    fi
    # shellcheck disable=SC2029
    ssh "${SSH_OPTS[@]}" -- "$HOST" "$sh"
  fi
}

ENV="$(cat -- ./libexec/{die,env}.sh | shell "${BSH[@]}")"
set -a
eval -- "$ENV"
set +a
printf -- '%s\n' "$ENV"

: "${ENV_HOME?}"
: "${ENV_ID?}"
: "${ENV_OSTYPE?}"

case "$ENV_OSTYPE" in
darwin*)
  OS=darwin
  ;;
linux*)
  case "$ENV_ID" in
  nixos)
    OS=nixos
    ;;
  ubuntu | debian)
    OS=ubuntu
    ;;
  *)
    set -x
    exit 2
    ;;
  esac
  ;;
msys | cygwin)
  OS=nt
  ;;
*)
  set -x
  exit 2
  ;;
esac

declare -A -- FFS ROOTS
FFS=([root]=1 [home]=0)
ROOTS=(
  ['root']=/
  ['home']="$ENV_HOME"
)

for FS in "${!FFS[@]}"; do
  SUDO="${FFS["$FS"]}"
  ROOT="${ROOTS["$FS"]}"
  SRC="var/tmp/$OS/$FS/"

  if ((SUDO)) && ((LOCAL)) && [[ $OS != nt ]]; then
    EX=(sudo --)
  else
    EX=()
  fi

  LINKS="./layers/$OS/$FS.sh"
  if [[ -x $LINKS ]]; then
    shell "${EX[@]}" "${BSH[@]}" <<< "$(< "$LINKS")"
  fi

  F=''
  for F in "$SRC"*; do
    break
  done
  if [[ -z $F ]]; then
    continue
  fi

  "${EX[@]}" ./layers/posix/home/.local/libexec/s9/rsync.sh "$OS" "$SRC" "$ROOT/" "$HOST" "${SSH_OPTS[@]}"
done

shell "${BSH[@]}" <<< "$(< ./libexec/essentials.sh)"
shell "${BSH[@]}" "$ENV_HOME/.local/opt/initd/make.sh" USERPROFILE="$ENV_HOME" "$@"
