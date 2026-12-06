#!/usr/bin/env -S -- bash -Eeuo pipefail -O inherit_errexit -O dotglob -O nullglob -O extglob -O failglob -O globstar

set -o pipefail
shopt -s inherit_errexit

OPTS='lgv:'
LONG_OPTS='local,global,version:'
GO="$(getopt --options="$OPTS" --longoptions="$LONG_OPTS" --name="$0" -- "$@")"
eval -- set -- "$GO"

GLOBAL=0
LOCAL=0
VERSION=
LANG=
while true; do
  case "$1" in
  -l | --local)
    LOCAL=1
    shift
    ;;
  -g | --global)
    GLOBAL=1
    shift
    ;;
  -v | --version)
    VERSION="$2"
    shift -- 2
    ;;
  --)
    shift -- 1
    break
    ;;
  *)
    exit 2
    ;;
  esac
done

LANG="$*"

if [[ -z $LANG ]]; then
  printf -- '%s\n' 'Please Enter a Language!'
  exit 2
fi

unset -- CURL_HOME

readarray -t -- PLUGINS < <(asdf plugin list || :)

PLUGIN_INSTALLED=0
for PLUGIN in "${PLUGINS[@]}"; do
  if [[ $PLUGIN == "$LANG" ]]; then
    PLUGIN_INSTALLED=1
    break
  fi
done

if ((PLUGIN_INSTALLED)); then
  asdf plugin update "$LANG"
else
  asdf plugin add "$LANG"
fi

LIST="$(asdf list "$LANG" || true)"
readarray -t -- INSTALLED <<< "$LIST"

if [[ -z $VERSION ]]; then
  if ! VERSION="$(asdf latest "$LANG")"; then
    printf -- '%s\n' "?? -v $LANG"
    asdf list all "$LANG"
  fi
fi

VERSION_INSTALLED=0
for VER in "${INSTALLED[@]}"; do
  VER="${VER##+([[:space:]*])}"
  VER="${VER%%+([[:space:]])}"
  if [[ $VER == "$VERSION" ]]; then
    VERSION_INSTALLED=1
    break
  fi
done

if ! ((VERSION_INSTALLED)); then
  asdf install "$LANG" "$VERSION"
fi

if ((LOCAL)); then
  asdf local "$LANG" "$VERSION"
fi

if ((VERSION_INSTALLED || GLOBAL)); then
  asdf reshim
fi

if ((GLOBAL)); then
  set -x

  SED=(sed -E)
  case "$OSTYPE" in
  darwin*)
    SED+=(-i'')
    ;;
  *)
    SED+=(-i)
    ;;
  esac

  touch -- "$HOME/.tool-versions"
  "${SED[@]}" -e "/^$LANG/d" -e $'$a\\' -- "$HOME/.tool-versions"
  printf -- '%s %s\n' "$LANG" "$VERSION" >> "$HOME/.tool-versions"
fi
