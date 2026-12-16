{ stable, ... }:
{
  paths = with stable; [
    delve
    go
    golangci-lint
    golangci-lint-langserver
    gopls
    (linkFarm "goimports" { "bin/goimports" = lib.getExe' gotools "goimports"; })
  ];
}
