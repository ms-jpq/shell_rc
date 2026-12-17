{ stable, ... }:
{
  paths = with stable; [
    powershell
    powershell-editor-services
  ];
}
