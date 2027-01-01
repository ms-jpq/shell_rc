#!/usr/bin/env -S -- bash -Eeuo pipefail -O inherit_errexit -O dotglob -O nullglob -O extglob -O failglob -O globstar

set -Eeuo pipefail
shopt -s inherit_errexit

SQ_FILE="$(realpath -e -- "$1")"
export -- SQ_FILE

umask 077
unset NVIM_SERVERNAME

read -r -d '' -- EDIT << 'VIM' || true
set noshelltemp nobackup nowritebackup noundofile
setlocal buftype=acwrite nomodified nofixeol
file pnvim://message

function! Save()
  silent write !sq --batch --quiet --overwrite encrypt --for-self --signer-self --output "$SQ_FILE"
  if v:shell_error
    throw '❌'
  endif
  setlocal nomodified
endfunction

autocmd BufWriteCmd <buffer> call Save()
VIM

NVIM=(
  nvim
  -u NONE
  -i NONE
  -n
  --cmd 'set nomodeline'
  -c "$EDIT" -
)

sq --quiet decrypt "$SQ_FILE" | "${NVIM[@]}"
