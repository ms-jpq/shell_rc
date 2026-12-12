local lib = require "goto.lib"

-- set terminal title
vim.opt.title = true
vim.opt.titlestring = [[「%t」]]

-- use 256 colours
vim.opt.termguicolors = true

-- remove welcome message
vim.opt.shortmess:append "AIW"

-- always show tabline
vim.opt.showtabline = 2

-- always show issues column
vim.opt.signcolumn = "yes"

-- show line count
vim.opt.number = true

-- dont show eob lines
vim.opt.fillchars = [[eob: ]]

-- always show status line
vim.opt.laststatus = 3

-- keep wrapped text indent
vim.opt.linebreak = true
vim.opt.breakindent = true
vim.opt.showbreak = "↳"

-- constant cursor styling
vim.opt.guicursor = ""

-- completion menu transparency
vim.opt.pumblend = 5

-- float win transparency
vim.opt.winblend = 5

do
  -- TODO: nvim 0.13
  local hl_op = vim.hl.hl_op or vim.hl.on_yank

  vim.api.nvim_create_autocmd({ "TextYankPost" }, {
    group = lib.group,
    callback = function()
      hl_op { higroup = "HighlightedyankRegion" }
    end,
  })
end

-- preview height
vim.opt.previewheight = 11
