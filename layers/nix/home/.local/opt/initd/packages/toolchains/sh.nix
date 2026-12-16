{ stable, ... }:
{
  paths = with stable; [
    awk-language-server
    bash
    bash-language-server
    jq-lsp
    shellcheck
    shfmt
    zsh
    (writeShellScriptBin "awk-fmt" ''
      set -o pipefail
      ${lib.getExe gawk} --pretty-print=/dev/stdout --file=/dev/stdin -- | ${lib.getExe gnused} -E -e 's#\t#  #g' --
    '')
  ];
}
