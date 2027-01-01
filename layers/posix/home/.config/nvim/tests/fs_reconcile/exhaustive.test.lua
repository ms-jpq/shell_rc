local T = require "tests.lib"

T.test({ "every declared reconciliation event is handled" }, function()
  local path = vim.fs.joinpath(T.root, "pack", "local", "start", "goto", "lua", "goto", "fs_reconcile", "worker.lua")
  local source = vim.fn.readblob(path)
  local declared, handled = {}, {}
  for tag in source:gmatch '\n%-%-%-| { type: "([%w_]+)"' do
    declared[tag] = true
  end

  for tag in source:gmatch 'event%.type%s*==%s*"([%w_]+)"' do
    handled[tag] = true
  end
  assert(next(declared))
  T.eq(declared, handled)
end)
