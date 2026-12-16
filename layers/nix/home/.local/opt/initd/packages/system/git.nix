{ stable, ... }:
{
  paths = with stable; [
    delta
    diffnav
    git
    lazygit
  ];
}
