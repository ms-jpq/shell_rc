{ stable, ... }:
let
  lsp = fetchGit {
    url = "https://github.com/jamesnvc/lsp_server";
    shallow = true;
  };
  swipl = stable.lib.getExe' stable.swi-prolog "swipl";
in
{
  paths = with stable; [
    swi-prolog
    (writeShellScriptBin "prolog-ls" ''
      set -Eeuo pipefail
      exec -- ${swipl} -q -s ${lsp}/prolog/lsp_server.pl -g lsp_server:main -t halt -- stdio
    '')
    (writeShellScriptBin "prolog-fmt" ''
      set -Eeuo pipefail
      FILE="$(mktemp)"
      trap 'rm -fr -- "$FILE"' EXIT
      cat > "$FILE"
      ${swipl} -q ${lsp}/app/formatter.pl -- --no-inplace -- "$FILE"
    '')
  ];
}
