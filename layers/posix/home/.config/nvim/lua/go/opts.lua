local lib = require "goto.lib"

-- do not exec arbitrary code
vim.o.modeline = false

-- limit .vim exec rights
vim.o.secure = true

-- use bash as shell
vim.o.shell = vim.env.COMSPEC or "bash"

if not lib.is_win then
  vim.g.python3_host_prog = "/usr/bin/python3"
end

-- min lines changed to report
vim.o.report = 0

-- no swap files
vim.o.swapfile = false

-- no hex or binary parsing
vim.o.nrformats = ""

vim.opt.formatoptions:append "r"

-- waiting time within a key sequence
vim.o.timeoutlen = 500
-- cursor hold time
vim.o.updatetime = 300
-- allow nav keys to wrap around
vim.opt.whichwrap:append "h,l,<,>,[,]"

-- enable mouse
vim.o.mouse = "a"
-- right click behaviour
vim.o.mousemodel = "popup_setpos"
-- double-click time
vim.o.mousetime = 250

-- scroll bound windows scroll horizontally as well
vim.opt.scrollopt:append { "hor" }

-- scroll activation margin
vim.o.scrolloff = 8
vim.o.sidescrolloff = 16
vim.o.smoothscroll = true

-- browser-like jumplist; restore view on navigation
vim.opt.jumpoptions:append { "stack", "view" }

-- rounded borders on all floating windows
vim.o.winborder = "rounded"

-- keep on-screen text stable across split open/close
vim.o.splitkeep = "screen"

-- ui for cmd auto complete
vim.o.wildcharm = vim.fn.char2nr "\t"
vim.o.wildignorecase = true
vim.o.wildmenu = true
vim.opt.wildmode:append { "longest:full" }

-- more history
vim.o.history = 10000

-- ignore case
vim.o.ignorecase = true
vim.o.smartcase = true
