#!/usr/bin/env -S -- bash -Eeuo pipefail -O inherit_errexit -O dotglob -O nullglob -O extglob -O failglob -O globstar

set -Eeuo pipefail
shopt -s inherit_errexit

: "${APPDATA?}"
: "${LOCALAPPDATA?}"
: "${USERPROFILE?}"

export -- MSYSTEM='MSYS' MSYS='winsymlinks:nativestrict'

PATH="/usr/bin:$PATH"

WINTMP="$LOCALAPPDATA/Temp"
LOCALLO="${LOCALAPPDATA}Low"
LOCALHI="${LOCALAPPDATA}High"

CONF="$USERPROFILE/.config"
PWSH="$USERPROFILE/Documents/PowerShell"
PS1="$CONF/powershell/Microsoft.PowerShell_profile.ps1"
PSPROFILE="$PWSH/Microsoft.PowerShell_profile.ps1"

CURL="$APPDATA/.curlrc"
BAT="$CONF/bat"
BTM="$CONF/bottom"

mkdir -v -p -- "$USERPROFILE/.local" "$LOCALHI" "$PWSH"
if ! [[ -L $CONF ]]; then
  powershell.exe New-Item -ItemType Junction -Path "$CONF" -Target "$LOCALAPPDATA"
fi
mkdir -v -p -- "$BAT" "$BTM"

declare -A -- LINKS=()
LINKS=(
  ["$APPDATA/bat"]="$BAT"
  ["$APPDATA/bottom"]="$BTM"
  ["$USERPROFILE/.cache"]="$WINTMP"
  ["$USERPROFILE/.local/opt"]="$LOCALHI"
  ["$USERPROFILE/.local/share"]="$APPDATA"
  ["$USERPROFILE/.local/state"]="$LOCALLO"
)

for FROM in "${!LINKS[@]}"; do
  TO="${LINKS["$FROM"]}"
  if ! [[ -L $FROM ]]; then
    P_FROM="$(dirname -- "$FROM")"
    P_TO="$(dirname -- "$TO")"
    mkdir -v -p -- "$P_FROM" "$P_TO"
    FROM="$(cygpath --windows -- "$FROM")"
    TO="$(cygpath --windows -- "$TO")"
    rm -fvr -- "$FROM"
    powershell.exe New-Item -ItemType Junction -Path "$FROM" -Target "$TO"
  fi
done

if [[ -f $PS1 ]] && ! [[ -L $PSPROFILE ]]; then
  ln -v -sTnfr -- "$PS1" "$PSPROFILE"
fi

if [[ -d "$CONF/curl" ]] && ! [[ -L $CURL ]]; then
  ln -v -sTnfr -- "$CONF/curl/.curlrc" "$CURL"
fi
