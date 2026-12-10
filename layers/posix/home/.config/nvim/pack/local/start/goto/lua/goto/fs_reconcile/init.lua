local async = require "goto.async"
local autocmd = require "goto.autocmd"
local lib = require "goto.lib"
local worker = require "goto.fs_reconcile.worker"

vim.opt.autoread = false
vim.opt.backup = false
vim.opt.writebackup = false

do
  vim.api.nvim_create_autocmd({ "QuitPre" }, {
    group = lib.group,
    command = [[silent! wall! ++p]],
  })

  vim.api.nvim_create_autocmd({ "FileChangedShell" }, {
    group = lib.group,
    callback = async(function(args)
      local dispatch = worker.get(args.buf)
      if dispatch then
        vim.v.fcs_choice = ""
        dispatch { type = "wake" }
      else
        vim.v.fcs_choice = "ask"
      end
    end),
  })

  vim.api.nvim_create_autocmd({ "BufUnload" }, {
    group = lib.group,
    callback = async(function(args)
      worker.detach(args.buf)
    end),
  })

  vim.api.nvim_create_autocmd({ "BufReadPost", "BufFilePost", "BufEnter" }, {
    group = lib.group,
    callback = async(function(args)
      lib.report(worker.attach, args.buf)
    end),
  })

  vim.api.nvim_create_autocmd({ "BufWritePre" }, {
    group = lib.group,
    callback = function(args)
      local data = args.data or {}
      if data.fs_reconcile then
        return
      end
      local written = vim.fn.resolve(vim.fn.fnamemodify(args.file, ":p"))
      local name = vim.api.nvim_buf_get_name(args.buf)
      local path = vim.fn.resolve(name)
      local dispatch = worker.get(args.buf)
      if dispatch then
        dispatch { type = "prepare_write", own = written == path }
      end
    end,
  })

  vim.api.nvim_create_autocmd({ "OptionSet" }, {
    group = lib.group,
    pattern = { "buftype", "modifiable", "readonly" },
    callback = async(function(args)
      local dispatch = worker.get(args.buf)
      if dispatch then
        dispatch { type = "wake" }
      end
      if args.match == "buftype" then
        if vim.bo[args.buf].buftype == "" then
          lib.report(worker.attach, args.buf)
        else
          worker.detach(args.buf)
        end
      end
    end),
  })

  autocmd.vim_enter(function()
    for _, buf in pairs(vim.api.nvim_list_bufs()) do
      async(lib.report)(worker.attach, buf)
    end
  end, { group = lib.group })
end
