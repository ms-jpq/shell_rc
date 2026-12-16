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
  ];
}
