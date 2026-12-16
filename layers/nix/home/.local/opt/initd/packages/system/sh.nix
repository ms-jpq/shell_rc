{ stable, ... }:
{
  paths = with stable; [
    dash
    fzf
    rlwrap
    starship
    zoxide
    zsh
    zsh-autosuggestions
    zsh-fzf-tab
    zsh-syntax-highlighting
  ];
  pathsToLink = [
    "/share/fzf-tab"
    "/share/zsh-autosuggestions"
    "/share/zsh-syntax-highlighting"
    "/share/zsh/site-functions"
  ];
}
