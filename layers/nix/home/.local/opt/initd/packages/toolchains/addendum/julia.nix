{ stable, ... }:
let
  extension = stable.vscode-extensions.julialang.language-julia;
  version = stable.lib.versions.majorMinor stable.julia-bin.version;
  project = "${extension}/share/vscode/extensions/julialang.language-julia/scripts/environments/languageserver/v${version}";
in
{
  paths = with stable; [
    julia-bin
    (writeShellScriptBin "julia-lsp" ''
      set -Eeuo pipefail
      exec -- ${lib.getExe julia-bin} --startup-file=no --project=${project} -e 'using LanguageServer; runserver()' -- "$@"
    '')
  ];
}
