{ stable, ... }:
{
  paths = with stable; [
    (writeShellScriptBin "lemminx" ''
      set -Eeuo pipefail
      WORKDIR="''${TMPDIR:-/tmp}"
      WORKDIR="''${WORKDIR%/}/lemminx"
      export -- JDK_JAVA_OPTIONS="''${JDK_JAVA_OPTIONS:+$JDK_JAVA_OPTIONS }\"-Dlemminx.workdir=$WORKDIR\""
      exec -- ${lib.getExe lemminx} "$@"
    '')
  ];
}
