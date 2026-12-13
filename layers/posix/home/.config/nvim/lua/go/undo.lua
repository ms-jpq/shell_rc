-- persistent undo
vim.o.undofile = true
vim.o.undolevels = 60

do
  vim.cmd.packadd [[nvim.undotree]]
  local undotree = require "undotree"

  vim.keymap.set({ "n" }, "U", undotree.open)
end
