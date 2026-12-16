local lib = require "goto.lib"

local pathsep = lib.is_win and ";" or ":"
local nix = vim.fs.joinpath(lib.home, ".local", "nix")

vim.opt.runtimepath:prepend(vim.fs.joinpath(nix, "pack", "nix", "start", "nvim-treesitter-grammars"))
vim.opt.packpath:prepend(nix)
vim.env.PATH = vim.fs.joinpath(nix, "bin") .. pathsep .. vim.env.PATH
