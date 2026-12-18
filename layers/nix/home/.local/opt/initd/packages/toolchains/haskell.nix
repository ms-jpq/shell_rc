{ stable, ... }:
{
  paths = with stable; [
    ghc
    haskell-language-server
    stylish-haskell
    (writeShellScriptBin "hls" ''
      set -Eeuo pipefail
      exec -- ${lib.getExe' haskell-language-server "haskell-language-server-wrapper"} "$@"
    '')
  ];
}
