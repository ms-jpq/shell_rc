{ stable, ... }:
{
  paths = with stable; [
    ltex-ls-plus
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
