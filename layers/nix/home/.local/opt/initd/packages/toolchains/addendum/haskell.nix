{ stable, ... }:
{
  paths = with stable; [
    ghc
    haskell-language-server
    stylish-haskell
    (linkFarm "hls" {
      "bin/hls" = lib.getExe' haskell-language-server "haskell-language-server-wrapper";
    })
  ];
}
