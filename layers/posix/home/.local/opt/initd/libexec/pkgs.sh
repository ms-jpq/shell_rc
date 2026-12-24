#!/usr/bin/env -S -- bash -Eeuo pipefail -O inherit_errexit -O dotglob -O nullglob -O extglob -O failglob -O globstar

set -Eeuo pipefail
shopt -s inherit_errexit

declare -A PRESENT
for MANAGER in winget apt-get brew; do
  LIST="packages/${MANAGER%-get}.txt"
  if ! [[ -f $LIST ]] || ! command -v -- "$MANAGER" > /dev/null; then
    continue
  fi

  case "$MANAGER" in
  winget)
    PKGS_JSON="$(mktemp)"
    trap 'rm -f -- "$PKGS_JSON"' EXIT
    winget export --disable-interactivity --accept-source-agreements --output "$PKGS_JSON"
    PKGS="$(jq --raw-output '.Sources[].Packages[].PackageIdentifier' "$PKGS_JSON")"
    ;;
  apt-get)
    PKGS="$(dpkg --get-selections | awk '$2 == "install" || $2 == "hold" { sub(/:.*/, "", $1); print $1 }')"
    ;;
  brew)
    PKGS="$(brew list --formula --full-name -1)"
    ;;
  *)
    set -x
    exit 2
    ;;
  esac

  PRESENT=()
  while IFS=$'\r' read -r PKG; do
    if [[ -n $PKG ]]; then
      PRESENT["$PKG"]=1
    fi
  done <<< "$PKGS"

  ADD=()
  RM=()
  while IFS=$' \t\r' read -r ACTION PKG; do
    case "$ACTION" in
    '' | '#'*)
      continue
      ;;
    +)
      if [[ -z ${PRESENT["$PKG"]:-} ]]; then
        ADD+=("$PKG")
      fi
      ;;
    -)
      if [[ -n ${PRESENT["$PKG"]:-} ]]; then
        RM+=("$PKG")
      fi
      ;;
    *)
      set -x
      exit 2
      ;;
    esac
  done < "$LIST"

  case "$MANAGER" in
  winget)
    for PKG in "${RM[@]}"; do
      winget uninstall --disable-interactivity --accept-source-agreements --id "$PKG"
    done
    ERROR_INTERNET_TIMEOUT='0x80072EE2'
    WINGET=(
      winget install
      --source winget
      --no-upgrade
      --disable-interactivity
      --accept-source-agreements --accept-package-agreements
      --exact --id
    )
    for PKG in "${ADD[@]}"; do
      STATUS=0
      "${WINGET[@]}" "$PKG" || STATUS=$?
      if ((STATUS == (ERROR_INTERNET_TIMEOUT & 255))); then
        STATUS=0
        "${WINGET[@]}" "$PKG" || STATUS=$?
      fi
      if ((STATUS != 0 && STATUS != (0x8A150061 & 255))); then
        printf -- '%s%s\n' '!!! --id ' "${PKG@Q}" >&2
        exit 1
      fi
    done
    ;;
  apt-get)
    if (("${#RM[@]}")); then
      sudo -- apt-get purge --yes -- "${RM[@]}"
      sudo -- apt-get autoremove --yes
    fi
    if (("${#ADD[@]}")); then
      sudo -- apt-get update
      sudo -- env -- DEBIAN_FRONTEND=noninteractive apt-get install --yes -- "${ADD[@]}" < /dev/null
      sudo -- apt-get autoremove --yes
      sudo -- apt-get clean
    fi
    ;;
  brew)
    if (("${#RM[@]}")); then
      brew uninstall -- "${RM[@]}"
    fi
    if (("${#ADD[@]}")); then
      if [[ -z ${CI:-} ]]; then
        brew update
        brew upgrade
      fi
      brew install --formula -- "${ADD[@]}"
      if [[ -z ${CI:-} ]]; then
        brew cleanup
      fi
    fi
    ;;
  *)
    set -x
    exit 2
    ;;
  esac
done

if command -v -- nix > /dev/null; then
  PROFILE="$HOME/.local/nix"
  PREFIX=()
  if [[ -n ${NIX_SUDO:-} ]]; then
    PREFIX=(sudo --)
  fi
  NIX=("${PREFIX[@]}" nix --extra-experimental-features 'nix-command flakes')
  "${NIX[@]}" flake lock --output-lock-file flake.lock
  "${NIX[@]}" build --impure --reference-lock-file flake.lock --no-link --profile "$PROFILE" -- '.#default'
  "${PREFIX[@]}" nix-env --profile "$PROFILE" --delete-generations +2
fi
