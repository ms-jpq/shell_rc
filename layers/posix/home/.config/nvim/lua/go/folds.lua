vim.o.foldmethod = "expr"
vim.o.foldexpr = "v:lua.vim.treesitter.foldexpr()"

-- use buffer text for folds
vim.o.foldtext = ""

-- close nested folds above this level
vim.o.foldlevel = 9

-- auto open / close folds
vim.opt.foldopen:append { "insert", "jump" }
-- vim.opt.foldclose = "all"
