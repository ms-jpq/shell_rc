{ stable, ... }:
{
  paths = with stable; [
    black
    isort
    mypy
    pyright
    python3
    python3Packages.pip
    python3Packages.ssort
  ];
}
