local lib = require "goto.lib"

-- set terminal title
vim.o.title = true
vim.o.titlestring = [[「%t」]]

-- use 256 colours
vim.o.termguicolors = true

-- remove welcome message
vim.opt.shortmess:append "AIW"

-- always show tabline
vim.o.showtabline = 2

-- always show issues column
vim.o.signcolumn = "yes"

-- show line count
vim.o.number = true

-- dont show eob lines
vim.o.fillchars = [[eob: ]]

-- always show status line
vim.o.laststatus = 3

-- keep wrapped text indent
vim.o.linebreak = true
vim.o.breakindent = true
vim.o.showbreak = "↳"

-- constant cursor styling
vim.o.guicursor = ""

-- completion menu transparency
vim.o.pumblend = 5

-- float win transparency
vim.o.winblend = 5

do
  -- TODO: nvim 0.13
  ---@diagnostic disable-next-line: deprecated
  local hl_op = vim.hl.hl_op or vim.hl.on_yank

  vim.api.nvim_create_autocmd({ "TextYankPost" }, {
    group = lib.group,
    callback = function()
      hl_op { higroup = "HighlightedyankRegion" }
    end,
  })
end

-- preview height
vim.o.previewheight = 11
