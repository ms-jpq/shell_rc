{ stable, ... }:
let
  extension = stable.vscode-extensions.svelte.svelte-vscode;
  modules = "${extension}/share/vscode/extensions/svelte.svelte-vscode/node_modules";
in
{
  paths = with stable; [
    (writeShellScriptBin "svelteserver" ''
      exec -- ${lib.getExe nodejs} ${modules}/svelte-language-server/bin/server.js "$@"
    '')
  ];
}
