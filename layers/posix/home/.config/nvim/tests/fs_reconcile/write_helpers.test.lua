local T = require "tests.lib"

for _, option in ipairs { "readonly", "fixendofline" } do
  for _, initial in ipairs { true, false } do
    T.test({ ("failed write restores %s=%s"):format(option, initial) }, function()
      local util = require "goto.fs_reconcile.util"
      local buf = vim.api.nvim_get_current_buf()
      vim.bo[buf][option] = initial
      T.patch(vim, "cmd", function()
        if option == "fixendofline" then
          assert(not vim.bo[buf].fixendofline)
        end
        vim.bo[buf][option] = not initial
        error "injected write failure"
      end)
      local ok, err = pcall(util.write, buf, "! ++p", option)
      assert(not ok and tostring(err):find("injected write failure", 1, true), tostring(err))
      T.eq(initial, vim.bo[buf][option])
    end)
  end
end

for _, case in ipairs {
  { name = "matching file", disk = "dog\n", confirmed = true },
  { name = "external edit", disk = "cat\n", confirmed = false },
  { name = "missing final newline", disk = "dog", confirmed = false },
} do
  T.test({ "confirm write with " .. case.name }, function()
    local util = require "goto.fs_reconcile.util"
    local path = T.file { "dog" }
    vim.cmd.edit(path)
    local buf = vim.api.nvim_get_current_buf()
    local tick = vim.api.nvim_buf_get_changedtick(buf)
    vim.fn.writefile(vim.split(case.disk, "\n", { plain = true }), path, "b")
    local base, saved_tick, confirmed = util.confirm_write(buf)
    T.eq(case.confirmed, confirmed)
    T.eq(case.confirmed, base.version ~= nil)
    T.eq(tick, saved_tick)
    T.eq("dog", base.text)
    assert(base.endofline)
    T.eq(case.disk, vim.fn.readblob(path))
  end)
end
