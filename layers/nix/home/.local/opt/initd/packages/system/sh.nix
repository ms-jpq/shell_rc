{ stable, ... }:
{
  paths = with stable; [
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
    "/share/fzf"
    "/share/fzf-tab"
    "/share/zsh-autosuggestions"
    "/share/zsh-syntax-highlighting"
    "/share/zsh/site-functions"
  ];
}
