{ stable, ... }:
{
  paths = with stable; [
    ltex-ls-plus
    presenterm
    typos-lsp
    vale
    vale-ls
  ];
}
