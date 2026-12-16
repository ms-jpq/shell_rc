{ stable, unstable, ... }:
let
  site = "share/nvim/site";
  treesitter = unstable.vimPlugins.nvim-treesitter;
  plugins = unstable.linkFarm "nvim-plugins" {
    "${site}/pack/nix/opt/fzf" = "${stable.fzf}/share/vim-plugins/fzf";
    "${site}/pack/nix/opt/gitsigns.nvim" = unstable.vimPlugins.gitsigns-nvim;
    "${site}/pack/nix/opt/vim-easy-align" = unstable.vimPlugins.vim-easy-align;
    "${site}/pack/nix/opt/vim-repeat" = unstable.vimPlugins.vim-repeat;
    "${site}/pack/nix/opt/vim-surround" = unstable.vimPlugins.vim-surround;
    "${site}/pack/nix/start/iceberg.vim" = unstable.vimPlugins.iceberg-vim;
    "${site}/pack/nix/start/nvim-lspconfig" = unstable.vimPlugins.nvim-lspconfig;
    "${site}/pack/nix/start/nvim-treesitter" = treesitter;
    "${site}/pack/nix/start/nvim-treesitter-context" = unstable.vimPlugins.nvim-treesitter-context;
    "${site}/pack/nix/start/nvim-treesitter-textobjects" =
      unstable.vimPlugins.nvim-treesitter-textobjects;
  };
  runtime = unstable.linkFarm "nvim-treesitter-runtime" (
    [
      {
        name = "${site}/queries";
        path = "${treesitter}/runtime/queries";
      }
    ]
    ++ map (parser: {
      name = "${site}/parser/${parser.language}.so";
      path = "${parser}/parser";
    }) treesitter.allGrammars
  );
in
{
  paths = [
    unstable.neovim
    plugins
    runtime
  ];
  pathsToLink = [
    "/share/nvim/runtime"
    "/${site}"
  ];
}
