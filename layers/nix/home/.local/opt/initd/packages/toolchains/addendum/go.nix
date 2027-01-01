{ stable, ... }:
{
  paths = with stable; [
    delve
    go
    golangci-lint
    golangci-lint-langserver
    gopls
    (lib.lowPrio gotools)
  ];
}
