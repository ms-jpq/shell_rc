{ unstable, ... }:
let
  site = "share/nvim/site";
  treesitter = unstable.vimPlugins.nvim-treesitter;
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
    runtime
  ];
  pathsToLink = [
    "/share/nvim/runtime"
    "/${site}"
  ];
}
