{ stable, ... }:
{
  paths = with stable; [
    harper
    ltex-ls-plus
    marksman
    mdx-language-server
    typos-lsp
    vale
    vale-ls
  ];
}
