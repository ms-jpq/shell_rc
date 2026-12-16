{ stable, unstable, ... }:
{
  paths = with stable; [
    fantomas
    unstable.dotnet-sdk
    unstable.fsautocomplete
    (writeShellScriptBin "OmniSharp" ''
      export -- OMNISHARPHOME="''${TMPDIR:-/tmp}"
      exec -- ${lib.getExe' unstable.omnisharp-roslyn "OmniSharp"} "$@"
    '')
  ];
}
