local lib = require "goto.lib"
local ns = vim.api.nvim_create_namespace "abcdefghijklmnopqrstuvwxyz"

local hl = "IncSearch"

local mark_signs = function(args)
  local buf = args.buf
  if not vim.api.nvim_buf_is_valid(buf) or not vim.api.nvim_buf_is_loaded(buf) then
    return
  end

  local count = vim.api.nvim_buf_line_count(buf)

  local marks = vim.list_extend(vim.fn.getmarklist(buf), vim.fn.getmarklist())
  vim.api.nvim_buf_clear_namespace(buf, ns, 0, -1)
  for _, mark in ipairs(marks) do
    local name = string.match(mark.mark, "^'([a-zA-Z])$")
    local mark_buf, row = unpack(mark.pos)
    if name and mark_buf == buf and row > 0 and row <= count then
      vim.api.nvim_buf_set_extmark(buf, ns, row - 1, 0, {
        sign_text = name,
        hl_mode = "combine",
        sign_hl_group = hl,
        number_hl_group = hl,
      })
    end
  end
end

vim.api.nvim_create_autocmd(
  { "BufEnter", "CursorHold", "CursorHoldI" },
  { group = lib.group, callback = lib.throttle(99, mark_signs) }
)
