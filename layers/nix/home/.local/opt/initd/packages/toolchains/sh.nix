{ stable, ... }:
{
  paths = with stable; [
    awk-language-server
    bash-language-server
    jq-lsp
    shellcheck
    shfmt
    (writeShellScriptBin "awk-fmt" ''
      set -Eeuo pipefail
      ${lib.getExe gawk} --pretty-print=/dev/stdout --file=/dev/stdin -- | ${lib.getExe gnused} -E -e 's#\t#  #g' --
    '')
  ];
}
