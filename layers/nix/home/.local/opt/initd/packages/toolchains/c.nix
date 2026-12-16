{ stable, ... }:
{
  paths = with stable; [
    ccls
    clang-tools
  ];
}
