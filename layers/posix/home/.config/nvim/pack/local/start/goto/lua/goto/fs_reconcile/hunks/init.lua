local async = require "goto.async"
local diff = require "goto.fs_reconcile.hunks.diff"
local lib = require "goto.lib"
local merge = require "goto.fs_reconcile.hunks.merge"
local util = require "goto.fs_reconcile.util"

local M = {}
local FLASH_SPAN = 200
local highlight_ns = vim.api.nvim_create_namespace "fs-reconcile"
local cursor_ns = vim.api.nvim_create_namespace "fs-reconcile-cursor"

---@class FsReconcileReplacement
---@field changes FsReconcileHunk[]
---@field endofline boolean

---@param sync boolean
---@param current FsReconcileBuffer
---@param target FsReconcileBuffer
---@return FsReconcileReplacement
M.plan = function(sync, current, target)
  local changes = sync and diff.plan(current.text, target.text) or async.work(diff.worker, current.text, target.text)
  if current.text == "" and target.text ~= "" then
    changes[1].finish = 1
  end
  return { changes = changes, endofline = target.endofline }
end

---@param buf integer
---@param replacement FsReconcileReplacement
---@param highlight? boolean
M.apply = function(buf, replacement, highlight)
  lib.scope(function(defer)
    local in_insert = vim.api.nvim_get_current_buf() == buf and lib.is_insert(vim.api.nvim_get_mode().mode)
    local cursors = {}
    defer(function()
      if vim.api.nvim_buf_is_valid(buf) then
        for _, cursor in pairs(cursors) do
          vim.api.nvim_buf_del_extmark(buf, cursor_ns, cursor.mark)
        end
      end
    end)

    for _, win in pairs(vim.api.nvim_list_wins()) do
      if vim.api.nvim_win_get_buf(win) == buf then
        local row, col = unpack(vim.api.nvim_win_get_cursor(win))
        local hunk = vim.iter(replacement.changes):find(function(hunk)
          return hunk.start < row and row <= hunk.finish
        end)
        local offset = hunk and hunk.finish - hunk.start == #hunk.records and row - hunk.start - 1 or 0
        cursors[win] = {
          col = col,
          offset = offset,
          mark = vim.api.nvim_buf_set_extmark(buf, cursor_ns, row - offset - 1, offset == 0 and col or 0, {
            right_gravity = hunk == nil,
          }),
        }
      end
    end

    vim.api.nvim_buf_call(buf, function()
      local changes = replacement.changes
      if #changes > 0 and not in_insert then
        vim.opt_local.undolevels = vim.bo.undolevels
      end
      for index = #changes, 1, -1 do
        local hunk = changes[index]
        if index < #changes then
          vim.cmd.undojoin()
        end

        local lines = vim
          .iter(hunk.records)
          :map(function(record)
            return vim.endswith(record, lib.LF) and string.sub(record, 1, -#lib.LF - 1) or record
          end)
          :totable()
        vim.api.nvim_buf_set_lines(buf, hunk.start, hunk.finish, true, lines)
        if highlight then
          vim.hl.range(
            buf,
            highlight_ns,
            "HighlightedyankRegion",
            { hunk.start, 0 },
            { hunk.start + #lines - 1, -1 },
            { timeout = FLASH_SPAN }
          )
        end
      end
      vim.bo[buf].endofline = replacement.endofline
    end)

    for win, cursor in pairs(cursors) do
      local row = unpack(vim.api.nvim_buf_get_extmark_by_id(buf, cursor_ns, cursor.mark, {}))
      if vim.api.nvim_win_is_valid(win) and vim.api.nvim_win_get_buf(win) == buf then
        local count = vim.api.nvim_buf_line_count(buf)
        vim.api.nvim_win_call(win, function()
          local view = vim.fn.winsaveview()
          vim.api.nvim_win_set_cursor(win, { math.min(row + cursor.offset + 1, count), cursor.col })
          view.lnum, view.col = unpack(vim.api.nvim_win_get_cursor(win))
          vim.fn.winrestview(view)
        end)
      end
    end

    if in_insert and vim.fn.pumvisible() == 1 then
      vim.fn.complete(vim.fn.col ".", {})
    end
  end)
end

---@param base string
---@param current string
---@param remote string
---@return string
local parallel_merge = function(base, current, remote)
  local text = merge.shortcut(base, current, remote)
  if text then
    return text
  end

  local parts = async.work(merge.prepare_worker, base, current, remote)
  local tasks = vim
    .iter(parts)
    :map(function(part)
      return function()
        return merge.trivial(unpack(part)) or async.work(merge.resolve_worker, unpack(part))
      end
    end)
    :totable()
  return string.sub(table.concat(async.all(tasks)), 1, -#lib.LF - 1)
end

---@param sync boolean
---@param base FsReconcileBuffer
---@param local_value FsReconcileBuffer
---@param remote FsReconcileBuffer
---@return FsReconcileBuffer
M.merge = function(sync, base, local_value, remote)
  local resolve = sync and merge.merge or parallel_merge
  return {
    text = resolve(base.text, local_value.text, remote.text),
    endofline = util.merge_endofline(base, local_value, remote),
  }
end

return M
