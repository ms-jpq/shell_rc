local async = require "goto.async"
local autocmd = require "goto.autocmd"
local lib = require "goto.lib"

local chooser_path = function(tmp)
  if vim.fn.filereadable(tmp) == 1 then
    local first = string.match(vim.fn.readblob(tmp), "[^\n]+")
    if first then
      return string.match(first, "^search://[^/]*/(.*)$") or first
    end
  end
  return nil
end

local spawn_yazi = function(path, previous)
  local win = vim.api.nvim_get_current_win()
  local picker = vim.api.nvim_create_buf(false, true)
  vim.bo[picker].filetype = "yazi"
  lib.keepalt_buffer(picker)

  lib.scope(function(defer)
    local tmp = vim.fn.tempname()
    defer(function()
      vim.fs.rm(tmp, { force = true })
    end)

    local _, code = async.fn.jobstart({ "yazi", "--chooser-file", tmp, "--", path }, { term = true })
    if code ~= 0 or not vim.api.nvim_buf_is_valid(picker) then
      return
    end
    if not vim.api.nvim_win_is_valid(win) or vim.api.nvim_win_get_buf(win) ~= picker then
      vim.api.nvim_buf_delete(picker, { force = true })
      return
    end

    vim.api.nvim_win_call(win, function()
      if previous > 0 and vim.api.nvim_buf_is_valid(previous) then
        lib.keepalt_buffer(previous)
      end
      vim.api.nvim_buf_delete(picker, { force = true })
      local selected = chooser_path(tmp)
      if selected then
        vim.cmd.edit(vim.fn.fnameescape(selected))
      end
    end)
  end)
end

vim.keymap.set(
  { "n" },
  [[<c-t>]],
  async(function()
    local path = vim.api.nvim_buf_get_name(0)
    if vim.fn.filereadable(path) == 0 then
      path = vim.fn.getcwd()
    end
    spawn_yazi(path, vim.api.nvim_get_current_buf())
  end)
)

vim.keymap.set(
  { "n" },
  [[<leader>t]],
  async(function()
    local path = vim.fn.getcwd()
    spawn_yazi(path, vim.api.nvim_get_current_buf())
  end)
)

do
  local netrw = function(args)
    local win = vim.fn.bufwinid(args.buf)
    if win == -1 then
      return
    end

    local name = vim.api.nvim_buf_get_name(args.buf)
    if name ~= "" and vim.fn.isdirectory(name) == 1 then
      async.scheduled()
      if not vim.api.nvim_buf_is_valid(args.buf) then
        return
      end
      if not vim.api.nvim_win_is_valid(win) or vim.api.nvim_win_get_buf(win) ~= args.buf then
        return
      end

      vim.api.nvim_win_call(
        win,
        async(function()
          vim.bo[args.buf].bufhidden = "wipe"
          spawn_yazi(name, vim.fn.bufnr "#")
        end)
      )
    end
  end

  -- replace directory buffers with yazi
  autocmd.vim_enter(function()
    async.scheduled()
    vim.api.nvim_create_autocmd({ "BufEnter" }, { group = lib.group, callback = async(netrw) })

    for _, buf in pairs(vim.api.nvim_list_bufs()) do
      netrw { buf = buf }
    end
  end)
end
