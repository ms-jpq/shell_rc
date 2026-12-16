{ stable, ... }:
{
  paths = with stable; [
    bash
    bash-language-server
    shellcheck
    shfmt
    zsh
  ];
}
