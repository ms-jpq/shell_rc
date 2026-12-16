{ stable, ... }:
{
  paths = with stable; [
    nginx-language-server
  ];
}
