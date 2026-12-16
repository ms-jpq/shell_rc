{ stable, unstable, ... }:
{
  paths = [
    unstable.neovim-unwrapped
    (stable.neovimUtils.packDir {
      nix = with stable.vimPlugins; {
        start = [
          fzf-wrapper
          iceberg-vim
          nvim-lspconfig
          nvim-treesitter-context
          nvim-treesitter-textobjects
          nvim-treesitter.withAllGrammars
        ];
        opt = [
          gitsigns-nvim
          vim-easy-align
          vim-repeat
          vim-surround
        ];
      };
    })
  ];
  pathsToLink = [
    "/share/nvim/runtime"
    "/pack"
  ];
}
