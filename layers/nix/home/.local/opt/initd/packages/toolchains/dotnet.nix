{ stable, unstable, ... }:
{
  paths = with stable; [
    fantomas
    unstable.dotnet-sdk
    unstable.fsautocomplete
    (writeShellScriptBin "OmniSharp" ''
      set -Eeuo pipefail
      export -- OMNISHARPHOME="''${TMPDIR:-/tmp}"
      exec -- ${lib.getExe' unstable.omnisharp-roslyn "OmniSharp"} "$@"
    '')
  ];
}
