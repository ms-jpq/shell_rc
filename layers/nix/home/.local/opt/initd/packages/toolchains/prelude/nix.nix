{ stable, ... }:
{
  paths = with stable; [
    nixd
    nixfmt
  ];
}
