{ stable, ... }:
{
  paths = with stable; [
    ghc
    haskell-language-server
    (writeShellScriptBin "hls" ''
      exec -- ${lib.getExe' haskell-language-server "haskell-language-server-wrapper"} "$@"
    '')
    stylish-haskell
  ];
}
