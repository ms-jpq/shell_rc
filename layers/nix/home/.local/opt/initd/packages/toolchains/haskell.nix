{ stable, ... }:
{
  paths = with stable; [
    ghc
    haskell-language-server
    stylish-haskell
    (writeShellScriptBin "hls" ''
      exec -- ${lib.getExe' haskell-language-server "haskell-language-server-wrapper"} "$@"
    '')
  ];
}
