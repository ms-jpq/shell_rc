local async = require "goto.async"
local autocmd = require "goto.autocmd"
local lib = require "goto.lib"
local proc = require "go.proc"

lib.report(vim.cmd.packloadall)
proc.pack "theme"

autocmd.vim_enter(function()
  local lsp_on = proc.pack "lsps"
  if lsp_on then
    lsp_on()
  end

  async.scheduled()

  proc.pack "coq-nvim"
  for _, dir in ipairs(vim.fn.globpath(vim.o.packpath, "pack/{nix,local}/opt/*", true, true)) do
    vim.cmd.packadd(vim.fs.basename(dir))
  end

  proc.pack "coq-3p"
  proc.pack "fzf"
  proc.pack "easyalign"
  proc.pack "gitsigns"
  proc.pack "treesitter"
end)
