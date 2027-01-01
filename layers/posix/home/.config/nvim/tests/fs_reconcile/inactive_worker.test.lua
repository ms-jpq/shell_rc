local T = require "tests.lib"

for _, action in ipairs { "detach", "rename" } do
  T.test({ action .. " during hunk planning discards the pending edit" }, function()
    local hunks = require "goto.fs_reconcile.hunks"
    local worker = require "goto.fs_reconcile.worker"
    local path, other = T.file { "dog" }, T.file { "cat" }
    require "goto.fs_reconcile"
    vim.cmd.edit(path)
    local buf = vim.api.nvim_get_current_buf()
    local plan = hunks.plan
    local interrupted = false
    T.patch(hunks, "plan", function(...)
      local replacement = plan(...)
      if action == "detach" then
        worker.detach(buf)
      else
        vim.cmd("noautocmd file " .. vim.fn.fnameescape(other))
      end
      interrupted = true
      return replacement
    end)

    vim.fn.writefile({ "remote dog" }, path)
    vim.api.nvim_exec_autocmds("FileChangedShell", { buffer = buf })
    T.eventually(function()
      return interrupted
    end)
    T.eq({ "dog" }, vim.api.nvim_buf_get_lines(buf, 0, -1, true))
    T.eq({ "remote dog" }, vim.fn.readfile(path))
    T.eq({ "cat" }, vim.fn.readfile(other))
    assert(not vim.bo[buf].modified)
  end)
end
