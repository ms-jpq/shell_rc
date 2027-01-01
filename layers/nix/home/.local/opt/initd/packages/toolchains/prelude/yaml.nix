{ stable, ... }:
{
  paths = with stable; [
    ansible-language-server
    yaml-language-server
  ];
}
