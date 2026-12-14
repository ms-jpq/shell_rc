local T = require "tests.lib"

T.test({ "every declared reconciliation input has a dispatcher case" }, function()
  local path = vim.fs.joinpath(T.root, "pack", "local", "start", "goto", "lua", "goto", "fs_reconcile", "worker.lua")
  local source = vim.fn.readblob(path)
  local declared, handled = {}, {}
  for tag in source:gmatch '\n%-%-%-| { type: "([%w_]+)"' do
    declared[tag] = true
  end

  local root = vim.treesitter.get_string_parser(source, "lua"):parse()[1]:root()
  local query = vim.treesitter.query.parse(
    "lua",
    [[
    ((function_declaration name: (identifier) @_name body: (block (if_statement) @switch))
     (#eq? @_name "advance"))
  ]]
  )
  for id, switch in query:iter_captures(root, source) do
    if query.captures[id] == "switch" then
      for _, branch in ipairs(vim.list_extend({ switch }, switch:field "alternative")) do
        local condition = unpack(branch:field "condition")
        if condition then
          for tag in vim.treesitter.get_node_text(condition, source):gmatch 'input%.type%s*==%s*"([%w_]+)"' do
            handled[tag] = true
          end
        end
      end
    end
  end
  assert(next(declared))
  T.eq(declared, handled)
end)
