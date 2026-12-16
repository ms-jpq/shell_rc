{ stable, ... }:
{
  paths = with stable; [
    presenterm
    typos-lsp
    vale
    vale-ls
    (linkFarm "remark" {
      "share/remark/node_modules" =
        "${mdx-language-server}/lib/node_modules/@mdx-js/language-server/node_modules";
    })
  ];
  pathsToLink = [ "/share/remark" ];
}
