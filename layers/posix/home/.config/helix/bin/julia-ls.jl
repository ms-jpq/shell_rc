#!/usr/bin/env -S -- bash -Eeuo pipefail -O inherit_errexit -O dotglob -O nullglob -O extglob -O failglob -O globstar
#=

set -o pipefail
shopt -s inherit_errexit

LIB="$HOME/.cache/helix-rt/more/julia-ls.jl/lib/julia-ls"
export -- JULIA_DEPOT_PATH="$LIB/depot"
exec -- julia --project="$LIB" "$0" "$@"
=#

using LanguageServer;
runserver()
