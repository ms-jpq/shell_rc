local T = require "tests.lib"

T.test({ "overlapping flushes share a write within each buffer" }, function()
  require "goto.fs_reconcile"
  local worker = require "goto.fs_reconcile.worker"
  local async = require "goto.async"
  local buffers = {}
  local writes, completions = {}, {}
  for _, name in ipairs { "Pip", "Fern" } do
    vim.cmd.edit(T.file { name })
    local buf = vim.api.nvim_get_current_buf()
    table.insert(buffers, buf)
    writes[buf], completions[buf] = 0, 0
    vim.api.nvim_create_autocmd("BufWritePost", {
      buffer = buf,
      callback = function()
        writes[buf] = writes[buf] + 1
      end,
    })
  end
  vim.cmd [[doautocmd VimEnter]]
  local submit = async(function(buf)
    T.eq(nil, worker.flush(buf))
    completions[buf] = completions[buf] + 1
  end)
  for _, buf in ipairs(buffers) do
    submit(buf)
    submit(buf)
  end
  T.eventually(function()
    return completions[buffers[1]] == 2 and completions[buffers[2]] == 2
  end)
  for _, buf in ipairs(buffers) do
    T.eq(1, writes[buf])
  end
end)
