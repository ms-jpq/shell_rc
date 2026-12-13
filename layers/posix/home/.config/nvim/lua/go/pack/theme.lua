local lib = require "goto.lib"

vim.o.background = [[light]]

vim.api.nvim_create_autocmd({ "ColorScheme" }, {
  group = lib.group,
  callback = function()
    vim.o.background = [[light]]
  end,
})

do
  -- https://github.com/EdenEast/nightfox.nvim
  -- vim.cmd [[colorscheme dayfox]]
end

do
  vim.cmd.colorscheme [[icefrog]]
end
