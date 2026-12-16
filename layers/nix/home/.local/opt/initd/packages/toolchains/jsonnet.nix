{ stable, ... }:
{
  paths = with stable; [
    jsonnet-language-server
  ];
}
