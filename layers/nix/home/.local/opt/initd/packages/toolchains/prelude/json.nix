{ stable, ... }:
{
  paths = with stable; [
    vscode-langservers-extracted
  ];
}
