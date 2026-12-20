#!/usr/bin/env -S -- bash -Eeuo pipefail -O inherit_errexit -O dotglob -O nullglob -O extglob -O failglob -O globstar

set -Eeuo pipefail
shopt -s inherit_errexit

HARDWARE_CONF='/etc/nixos/hardware-configuration.nix'
HARDWARE_NIX=''
SSH_DIR='/etc/ssh'

case "$OSTYPE" in
linux*)
  # shellcheck disable=SC1091
  source -- /etc/os-release
  NPROC="$(nproc)"
  MEMBYTES_KB="$(awk '/MemTotal/ { print $2 }' < /proc/meminfo)"
  MEMBYTES=$((MEMBYTES_KB * 1024))
  if [[ -f $HARDWARE_CONF ]]; then
    HARDWARE_NIX="$(< "$HARDWARE_CONF")"
  fi
  ;;
darwin*)
  ID="$(sw_vers -productName)"
  VERSION_ID="$(sw_vers -productVersion)"
  VERSION_CODENAME="$VERSION_ID"
  NPROC="$(sysctl -n hw.physicalcpu)"
  MEMBYTES="$(sysctl -n hw.memsize)"
  ;;
msys | cygwin)
  PATH="/usr/bin:$PATH"
  : "${USERPROFILE?}"
  : "${PROGRAMDATA:=${ProgramData?}}"

  HOME="$USERPROFILE"
  SSH_DIR="$(cygpath -u -- "$PROGRAMDATA")/ssh"
  ID="$(powershell.exe 'Get-ComputerInfo | Select-Object -ExpandProperty WindowsEditionId' | tr -d -- '\r')"
  VERSION_ID="$(powershell.exe 'Get-ComputerInfo | Select-Object -ExpandProperty WindowsVersion' | tr -d -- '\r')"
  VERSION_CODENAME="$VERSION_ID"
  NPROC="$(nproc)"
  MEMBYTES="$(powershell.exe 'Get-WmiObject -Class Win32_ComputerSystem | Select-Object -ExpandProperty TotalPhysicalMemory' | tr -d -- '\r')"
  ;;
*)
  exit 1
  ;;
esac

SSH_PUBKEY=''
SSH_PUBKEY_FILE="$SSH_DIR/ssh_host_ed25519_key.pub"
if [[ -f $SSH_PUBKEY_FILE ]] && [[ -r $SSH_PUBKEY_FILE ]]; then
  SSH_PUBKEY="$(< "$SSH_PUBKEY_FILE")"
  SSH_PUBKEY="${SSH_PUBKEY%$'\r'}"
fi

tee <<- EOF
ENV_HARDWARE_NIX=${HARDWARE_NIX@Q}
ENV_HOME=${HOME@Q}
ENV_HOSTNAME=${HOSTNAME@Q}
ENV_HOSTTYPE=${HOSTTYPE@Q}
ENV_ID=${ID@Q}
ENV_MEMBYTES=${MEMBYTES@Q}
ENV_NPROC=${NPROC@Q}
ENV_OSTYPE=${OSTYPE@Q}
ENV_SSH_PUBKEY=${SSH_PUBKEY@Q}
ENV_VERSION_CODENAME=${VERSION_CODENAME@Q}
ENV_VERSION_ID=${VERSION_ID@Q}
EOF
