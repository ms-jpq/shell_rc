{ stable, ... }:
{
  paths = with stable; [
    powershell
    powershell-editor-services
  ];
  pathsToLink = [ "/lib/powershell-editor-services" ];
}
