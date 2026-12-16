{ stable, ... }:
{
  paths = with stable; [
    ghc
    haskell-language-server
    stylish-haskell
  ];
}
