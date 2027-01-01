local T = require "tests.lib"

T.test({ "a global BufWriteCmd does not suppress reconciliation", timeout = 10000 }, function()
  local path = T.file { "base" }
  local writes = 0
  vim.api.nvim_create_autocmd({ "BufWriteCmd" }, {
    pattern = "*",
    callback = function()
      writes = writes + 1
    end,
  })

  vim.cmd.edit(path)
  require "goto.fs_reconcile"
  vim.cmd [[doautocmd VimEnter]]
  assert(vim.b.__fs_reconcile__ ~= nil)

  vim.api.nvim_buf_set_lines(0, 0, -1, true, { "local" })
  vim.cmd.write()
  assert(writes == 1)
  assert(vim.deep_equal(vim.fn.readfile(path), { "local" }))
  assert(not vim.bo.modified)
end)
