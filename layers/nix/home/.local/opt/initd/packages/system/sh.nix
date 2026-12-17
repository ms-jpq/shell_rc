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
}
