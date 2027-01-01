local T = require "tests.lib"

T.test({ "consecutive writes use the last save as their base" }, function()
  require "goto.fs_reconcile"
  local path = T.file { "dog" }
  vim.cmd.edit(path)
  for _, line in ipairs { "first dog", "second dog" } do
    vim.api.nvim_buf_set_lines(0, 0, -1, true, { line })
    vim.cmd.write()
    T.eq({ line }, vim.fn.readfile(path))
  end
end)

for _, command in ipairs { "write", "write ++p", "write!" } do
  T.test({ command .. " with simultaneous local and external edits" }, function()
    require "goto.fs_reconcile"
    local path = T.file { "dog", "separator", "base" }
    vim.cmd.edit(path)
    local writes = 0
    vim.api.nvim_create_autocmd("BufWritePost", {
      buffer = 0,
      callback = function()
        writes = writes + 1
      end,
    })

    vim.api.nvim_buf_set_lines(0, 2, 3, true, { "local" })
    vim.fn.writefile({ "remote", "dog", "separator", "base" }, path)
    T.patch(require "goto.async", "work", function()
      error "manual writes must complete synchronously"
    end)
    vim.cmd(command)

    local expected = { "dog", "separator", "local" }
    if command ~= "write!" then
      table.insert(expected, 1, "remote")
    end
    T.eq(expected, vim.fn.readfile(path))
    T.eq(expected, vim.api.nvim_buf_get_lines(0, 0, -1, true))
    assert(not vim.bo.modified)
    require("goto.async").sleep(500)
    T.eq(1, writes)
  end)
end
