local T = require "tests.lib"

T.test({ "a new document uses its own buffer's edit time and tick" }, function()
  local util = require "goto.fs_reconcile.util"
  local buf = vim.api.nvim_create_buf(true, false)
  local path = T.file { "dog" }
  local clean = util.new_state(buf, path)
  T.eq({ path = path, changedtick = vim.api.nvim_buf_get_changedtick(buf) }, clean)

  vim.api.nvim_buf_set_lines(buf, 0, -1, true, { "dog" })
  local before = vim.uv.hrtime()
  local dirty = util.new_state(buf, path)
  T.eq(vim.api.nvim_buf_get_changedtick(buf), dirty.changedtick)
  assert(dirty.local_at and before <= dirty.local_at and dirty.local_at <= vim.uv.hrtime())
  assert(not clean.local_at)
end)

T.test({ "quiet period is measured in whole milliseconds and never goes negative" }, function()
  local util = require "goto.fs_reconcile.util"
  local start = 9000000000
  for _, case in ipairs {
    { 0, 100 },
    { 12500000, 87 },
    { 99000000, 1 },
    { 100000000, 0 },
    { 101000000, 0 },
  } do
    local elapsed, expected = unpack(case)
    T.eq(expected, util.remaining(start + elapsed, start, 100), case)
  end
end)
