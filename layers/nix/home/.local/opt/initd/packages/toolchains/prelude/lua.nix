{ stable, ... }:
{
  paths = with stable; [
    lua
    lua-language-server
    stylua
  ];
}
