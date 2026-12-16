{ stable, ... }:
{
  paths = with stable; [
    vim-language-server
    vim-vint
  ];
}
