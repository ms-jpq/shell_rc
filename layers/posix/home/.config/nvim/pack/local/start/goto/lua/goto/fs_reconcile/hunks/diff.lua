local lib = require "goto.lib"

local M = {}

---@class FsReconcileRange
---@field start integer
---@field finish integer

---@class FsReconcileHunk : FsReconcileRange
---@field records string[]

---@param text string
---@return string[]
M.records = function(text)
  if text == "" then
    return {}
  end
  local records = {}
  for record in string.gmatch(text .. lib.LF, ".-" .. lib.LF) do
    table.insert(records, record)
  end
  return records
end

---@param before_records string[]
---@param after_records string[]
---@return FsReconcileHunk[]
M.plan_records = function(before_records, after_records)
  local indices =
    assert(vim.text.diff(table.concat(before_records), table.concat(after_records), { result_type = "indices" }))
  ---@cast indices integer[][]
  return vim
    .iter(indices)
    :map(function(hunk)
      local old_start, old_count, new_start, new_count = unpack(hunk)
      local start = old_start - (old_count == 0 and 0 or 1)
      return {
        start = start,
        finish = start + old_count,
        records = vim.list_slice(after_records, new_start, new_start + new_count - 1),
      }
    end)
    :totable()
end

---@param before string
---@param after string
---@return FsReconcileHunk[]
M.plan = function(before, after)
  return M.plan_records(M.records(before), M.records(after))
end

---@param before string
---@param after string
---@return FsReconcileHunk[]
M.worker = function(before, after)
  local diff = require "goto.fs_reconcile.hunks.diff"
  return diff.plan(before, after)
end

return M
