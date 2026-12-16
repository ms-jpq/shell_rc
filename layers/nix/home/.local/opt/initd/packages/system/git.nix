{ stable, ... }:
{
  paths = with stable; [
    delta
    diffnav
    lazygit
  ];
}
