local diff = require "goto.fs_reconcile.hunks.diff"
local lib = require "goto.lib"

local M = {}

---@param base string
---@param local_text string
---@param remote_text string
---@param prefix_boundary string
---@param suffix_boundary string
---@return string?
local extension = function(base, local_text, remote_text, prefix_boundary, suffix_boundary)
  local shorter, longer = local_text, remote_text
  if #shorter > #longer then
    shorter, longer = longer, shorter
  end
  if
    (vim.startswith(shorter, base) and vim.startswith(longer, shorter .. prefix_boundary))
    or (vim.endswith(shorter, base) and vim.endswith(longer, suffix_boundary .. shorter))
  then
    return longer
  end
end

---@param base string
---@param local_text string
---@param remote_text string
---@return string?
M.trivial = function(base, local_text, remote_text)
  if local_text == remote_text or remote_text == base then
    return local_text
  elseif local_text == base then
    return remote_text
  end
end

---@param base string
---@param local_text string
---@param remote_text string
---@return string?
M.shortcut = function(base, local_text, remote_text)
  local boundary = base == "" and "" or lib.LF
  return M.trivial(base, local_text, remote_text) or extension(base, local_text, remote_text, boundary, boundary)
end

---@param left string
---@param right string
---@return string?
local record_extension = function(left, right)
  return extension("", left, right, "", lib.LF)
end

---@class FsReconcileHunkComponent : FsReconcileRange
---@field local_patches FsReconcileHunk[]
---@field remote_patches FsReconcileHunk[]

---@alias FsReconcileMergePart string[]

---@param hunk FsReconcileHunk
---@return boolean
local insertion = function(hunk)
  return hunk.start == hunk.finish
end

---@param hunk FsReconcileHunk
---@return boolean
local resize = function(hunk)
  return hunk.finish - hunk.start ~= #hunk.records
end

---@param hunks FsReconcileHunk[]
---@param split_deletions boolean?
---@return FsReconcileHunk[]
local atomize = function(hunks, split_deletions)
  local patches = {}

  for _, hunk in ipairs(hunks) do
    if not resize(hunk) or (split_deletions and #hunk.records == 0) then
      for start = hunk.start, hunk.finish - 1 do
        table.insert(patches, { start = start, finish = start + 1, records = { hunk.records[start - hunk.start + 1] } })
      end
    else
      table.insert(patches, hunk)
    end
  end

  return patches
end

---@param base_records string[]
---@param patches FsReconcileHunk[]
---@param index integer
---@return FsReconcileRange?
local repeated_range = function(base_records, patches, index)
  local hunk = patches[index]
  if not insertion(hunk) then
    return
  end
  local start, finish = hunk.start, hunk.finish
  local lower = index > 1 and patches[index - 1].finish or 0
  local upper = patches[index + 1] and patches[index + 1].start or #base_records
  local count = #hunk.records
  while start > lower and base_records[start] == hunk.records[(start - hunk.start - 1) % count + 1] do
    start = start - 1
  end
  while finish < upper and base_records[finish + 1] == hunk.records[(finish - hunk.finish) % count + 1] do
    finish = finish + 1
  end
  if start < finish then
    return { start = start, finish = finish }
  end
end

---@param ranges vim.Iter<FsReconcileRange>
---@return fun(range: FsReconcileRange?): boolean
local intersections = function(ranges)
  local current = ranges:next()
  return function(range)
    if not range then
      return false
    end
    while current and current.finish <= range.start do
      current = ranges:next()
    end
    return current ~= nil and current.start < range.finish
  end
end

---@param base_records string[]
---@param local_records string[]
---@param remote_records string[]
---@param split_deletions boolean?
---@return FsReconcileHunk[]
---@return FsReconcileHunk[]
local changes = function(base_records, local_records, remote_records, split_deletions)
  local local_patches = atomize(diff.plan_records(base_records, local_records), split_deletions)
  local remote_patches = atomize(diff.plan_records(base_records, remote_records), split_deletions)

  local deleted = intersections(vim.iter(local_patches):filter(function(hunk)
    return #hunk.records == 0
  end))
  local extended = intersections(vim.iter(local_patches):enumerate():map(function(index)
    return repeated_range(base_records, local_patches, index)
  end))

  local remaining = {}
  for index, hunk in ipairs(remote_patches) do
    local conflict = (#hunk.records == 0 and extended(hunk))
      or (insertion(hunk) and deleted(repeated_range(base_records, remote_patches, index)))
    if not conflict then
      table.insert(remaining, hunk)
    end
  end
  return local_patches, remaining
end

---@param left FsReconcileHunk
---@param right FsReconcileHunk
---@return boolean
local overlaps = function(left, right)
  return (left.start < right.finish and right.start < left.finish)
    or (insertion(left) and insertion(right) and left.start == right.start)
end

---@param left FsReconcileHunk
---@param right FsReconcileHunk
---@return boolean
local conflicts = function(left, right)
  return overlaps(left, right)
    or (insertion(left) and resize(right) and left.start == right.finish)
    or (insertion(right) and resize(left) and right.start == left.finish)
end

---@param component FsReconcileHunkComponent
---@param hunk FsReconcileHunk
---@param local_patch boolean
---@param related fun(left: FsReconcileHunk, right: FsReconcileHunk): boolean
---@return boolean
local joins = function(component, hunk, local_patch, related)
  local others = local_patch and component.remote_patches or component.local_patches
  for _, other in ipairs(others) do
    if related(hunk, other) then
      return true
    end
  end
  return false
end

---@param left FsReconcileHunk
---@param right FsReconcileHunk
---@return boolean
local precedes = function(left, right)
  if left.start ~= right.start then
    return left.start < right.start
  end
  local left_insert, right_insert = insertion(left), insertion(right)
  return left_insert and not right_insert
end

---@param local_patches FsReconcileHunk[]
---@param remote_patches FsReconcileHunk[]
---@param related fun(left: FsReconcileHunk, right: FsReconcileHunk): boolean
---@return fun(): FsReconcileHunkComponent?
local components = function(local_patches, remote_patches, related)
  return coroutine.wrap(function()
    local i, j = 1, 1
    local component
    while local_patches[i] or remote_patches[j] do
      local left, right = local_patches[i], remote_patches[j]
      local local_patch = not right or (left and precedes(left, right))
      local hunk = local_patch and left or right
      if component and not joins(component, hunk, local_patch, related) then
        coroutine.yield(component)
        component = nil
      end
      component = component or { start = hunk.start, finish = hunk.finish, local_patches = {}, remote_patches = {} }
      component.finish = math.max(component.finish, hunk.finish)
      if local_patch then
        table.insert(component.local_patches, hunk)
        i = i + 1
      else
        table.insert(component.remote_patches, hunk)
        j = j + 1
      end
    end
    if component then
      coroutine.yield(component)
    end
  end)
end

---@param left string[]
---@param right string[]
---@return string[]
local combine_insertions = function(left, right)
  if record_extension(table.concat(left), table.concat(right)) then
    return #left > #right and left or right
  end
  return vim.list_extend(left, right)
end

---@param base_records string[]
---@param patches FsReconcileHunk[]
---@param offset integer
---@return string[]
local apply = function(base_records, patches, offset)
  local records = {}
  local cursor = 0

  for _, hunk in ipairs(patches) do
    local start, finish = hunk.start - offset, hunk.finish - offset
    vim.list_extend(records, base_records, cursor + 1, start)
    vim.list_extend(records, hunk.records)
    cursor = finish
  end

  return vim.list_extend(records, base_records, cursor + 1)
end

---@param component FsReconcileHunkComponent
---@return FsReconcileHunk[]
local merge_component = function(component)
  if #component.local_patches == 0 then
    return component.remote_patches
  elseif #component.remote_patches == 0 then
    return component.local_patches
  end
  local start, finish = component.start, component.finish
  if start ~= finish then
    return component.local_patches
  end
  local left = apply({}, component.local_patches, start)
  local right = apply({}, component.remote_patches, start)
  return { { start = start, finish = finish, records = combine_insertions(left, right) } }
end

---@param text string
---@return string[]
local character_records = function(text)
  text = string.sub(text, 1, -#lib.LF - 1)
  local records = {}
  local start = 1

  for index = 2, #text + 1 do
    local byte = string.byte(text, index)
    if not byte or byte < 128 or byte >= 192 then
      local character = string.sub(text, start, index - 1)
      table.insert(records, character == lib.LF and lib.LF or character .. lib.LF)
      start = index
    end
  end
  return records
end

---@param base string
---@param local_text string
---@param remote_text string
---@return string
M.resolve = function(base, local_text, remote_text)
  local text = M.trivial(base, local_text, remote_text)
  if text then
    return text
  elseif base == "" then
    return record_extension(local_text, remote_text) or local_text .. remote_text
  elseif local_text == "" or remote_text == "" then
    return local_text
  end

  local local_records = character_records(local_text)
  local remote_records = character_records(remote_text)
  local base_records = character_records(base)

  local patches = {}
  local local_patches, remote_patches = changes(base_records, local_records, remote_records)
  for component in components(local_patches, remote_patches, conflicts) do
    vim.list_extend(patches, merge_component(component))
  end

  local records = apply(base_records, patches, 0)
  for index, record in ipairs(records) do
    records[index] = record == lib.LF and lib.LF or string.sub(record, 1, -#lib.LF - 1)
  end
  return table.concat(records) .. lib.LF
end

---@param records string[]
---@return string
local records_text = function(records)
  return string.sub(table.concat(records), 1, -#lib.LF - 1)
end

---@param base string
---@param local_text string
---@param remote_text string
---@return fun(): FsReconcileMergePart?
M.prepare = function(base, local_text, remote_text)
  return coroutine.wrap(function()
    local base_records = diff.records(base)
    local cursor = 0
    local unchanged = function(finish)
      if cursor < finish then
        local text = table.concat(base_records, "", cursor + 1, finish)
        coroutine.yield { text, text, text }
      end
    end
    local local_patches, remote_patches =
      changes(base_records, diff.records(local_text), diff.records(remote_text), true)

    for component in components(local_patches, remote_patches, overlaps) do
      local start, finish = component.start, component.finish
      unchanged(start)
      local before = vim.list_slice(base_records, start + 1, finish)
      coroutine.yield {
        table.concat(before),
        table.concat(apply(before, component.local_patches, start)),
        table.concat(apply(before, component.remote_patches, start)),
      }
      cursor = finish
    end
    unchanged(#base_records)
  end)
end

---@param base string
---@param local_text string
---@param remote_text string
---@return string
M.merge = function(base, local_text, remote_text)
  local text = M.shortcut(base, local_text, remote_text)
  if text then
    return text
  end

  local parts = {}
  for part in M.prepare(base, local_text, remote_text) do
    table.insert(parts, M.resolve(unpack(part)))
  end
  return records_text(parts)
end

---@param base string
---@param local_text string
---@param remote_text string
---@return FsReconcileMergePart[]
M.prepare_worker = function(base, local_text, remote_text)
  return vim.iter(require("goto.fs_reconcile.hunks.merge").prepare(base, local_text, remote_text)):totable()
end

---@param base string
---@param local_text string
---@param remote_text string
---@return string
M.resolve_worker = function(base, local_text, remote_text)
  return require("goto.fs_reconcile.hunks.merge").resolve(base, local_text, remote_text)
end

return M
