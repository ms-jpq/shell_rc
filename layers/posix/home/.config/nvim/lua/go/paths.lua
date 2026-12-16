local lib = require "goto.lib"

local pathsep = lib.is_win and ";" or ":"
local nix = vim.fs.joinpath(lib.home, ".local", "nix")
local runtime = vim.fs.joinpath(lib.home, ".cache", "helix-rt")

do
  vim.opt.runtimepath:prepend(vim.fs.joinpath(nix, "pack", "nix", "start", "nvim-treesitter-grammars"))
  vim.opt.packpath:prepend(nix)
  vim.opt.packpath:append(vim.fs.joinpath(runtime, "nvim"))
end

local paths = {
  vim.fs.joinpath(nix, "bin"),
  vim.fn.globpath(runtime, "{more,go}/*/bin", true, true),
  vim.env.PATH,
  vim.fn.globpath(runtime, "{ruby,php}/*/bin", true, true),
  vim.fn.globpath(runtime, "nodejs/*/node_modules/.bin", true, true),
  vim.fn.globpath(runtime, "python/*/venv/{Scripts,bin}", true, true),
}

local flat = vim.iter(paths):flatten():totable()
vim.env.PATH = table.concat(flat, pathsep)
