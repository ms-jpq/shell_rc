local lib = require "goto.lib"

---@class FsReconcileReadStates
---@field OPAQUE "opaque"
---@field UNSTABLE "unstable"

---@class FsReconcileBuffer
---@field text string
---@field endofline boolean

---@class FsReconcileBase: FsReconcileBuffer
---@field version? uv.fs_stat.result
---@field encoding string

---@class FsReconcileState
---@field path string
---@field changedtick integer
---@field base? FsReconcileBase
---@field local_at? integer
---@field remote_at? integer

---@class FsReconcilePoller
---@field close fun()

---@class FsReconcileSnapshot: FsReconcileBuffer
---@field changedtick integer

---@class FsReconcileWriteSnapshot: FsReconcileSnapshot, FsReconcileBase

local M = {}
local MAX_BYTES = 2 * 1024 * 1024
local UTF8_BOM = "\239\187\191"
local DOS_EOF = "\026"

---@type FsReconcileReadStates
M.READ = {
  OPAQUE = "opaque",
  UNSTABLE = "unstable",
}

---@param now integer
---@param at integer
---@param quiet integer
---@return integer
M.remaining = function(now, at, quiet)
  return math.max(0, math.floor(quiet - lib.ns_to_ms(now - at)))
end

---@param buf integer
---@param path string
---@return FsReconcileState
M.new_state = function(buf, path)
  return {
    path = path,
    changedtick = vim.api.nvim_buf_get_changedtick(buf),
    local_at = vim.bo[buf].modified and vim.uv.hrtime() or nil,
  }
end

---@param left? uv.fs_stat.result
---@param right? uv.fs_stat.result
---@return boolean
M.same_identity = function(left, right)
  return left ~= nil and right ~= nil and left.dev == right.dev and left.ino == right.ino
end

---@param left? uv.fs_stat.result
---@param right? uv.fs_stat.result
---@return boolean
M.same_version = function(left, right)
  return left ~= nil
    and right ~= nil
    and left.dev == right.dev
    and left.ino == right.ino
    and left.size == right.size
    and left.mtime.sec == right.mtime.sec
    and left.mtime.nsec == right.mtime.nsec
    and left.ctime.sec == right.ctime.sec
    and left.ctime.nsec == right.ctime.nsec
end

---@param left? uv.fs_stat.result
---@param right? uv.fs_stat.result
---@return boolean
M.same_observation = function(left, right)
  return (left == nil and right == nil) or M.same_version(left, right)
end

---@param left FsReconcileBuffer
---@param right FsReconcileBuffer
---@return boolean
M.same_buffer = function(left, right)
  return left.text == right.text and left.endofline == right.endofline
end

---@param buf integer
---@return string
local buffer_encoding = function(buf)
  local fileencoding = vim.bo[buf].fileencoding
  return fileencoding ~= "" and fileencoding or vim.o.encoding
end

---@param buf integer
---@return FsReconcileBase
M.empty = function(buf)
  return { text = "", endofline = vim.bo[buf].endofline, encoding = buffer_encoding(buf) }
end

---@param text string
---@return FsReconcileBuffer
M.from_text = function(text)
  local endofline = vim.endswith(text, lib.LF)
  if endofline then
    text = string.sub(text, 1, -#lib.LF - 1)
  end
  return { text = text, endofline = endofline }
end

---@param base FsReconcileBuffer
---@param local_value FsReconcileBuffer
---@param remote FsReconcileBuffer
---@return boolean
M.merge_endofline = function(base, local_value, remote)
  if local_value.endofline == remote.endofline then
    return local_value.endofline
  elseif local_value.endofline == base.endofline then
    return remote.endofline
  end
  return local_value.endofline
end

---@param snapshot FsReconcileBuffer
---@param output string
---@return FsReconcileBuffer
M.format_output = function(snapshot, output)
  local target = M.from_text(output)
  target.endofline = snapshot.endofline
  return target
end

---@param path string
---@param base FsReconcileBase
---@return boolean
M.unchanged = function(path, base)
  return M.same_observation(base.version, vim.uv.fs_stat(path))
end

---@param buf integer
---@return FsReconcileSnapshot
M.buffer = function(buf)
  local lines = vim.api.nvim_buf_get_lines(buf, 0, -1, true)
  return {
    text = table.concat(lines, lib.LF),
    endofline = vim.bo[buf].endofline,
    changedtick = vim.api.nvim_buf_get_changedtick(buf),
  }
end

---@param path string
---@param interval integer
---@param wake fun()
---@return FsReconcilePoller?
M.poller = function(path, interval, wake)
  local timer = vim.uv.new_timer()
  if not timer then
    return
  end
  local initialized = false
  local request, previous, previous_error
  local observe = vim.schedule_wrap(function(err, version)
    if timer:is_closing() then
      return
    end
    local changed = not initialized or err ~= previous_error or not M.same_observation(previous, version)
    initialized, previous, previous_error = true, version, err
    if changed then
      wake()
    end
  end)
  local on_stat = function(err, version)
    request = nil
    observe(err, version)
  end
  if
    not timer:start(0, interval, function()
      if not request then
        request = vim.uv.fs_stat(path, on_stat)
      end
    end)
  then
    timer:close()
    return
  end
  return {
    close = function()
      if not timer:is_closing() then
        timer:stop()
        timer:close()
        if request then
          vim.uv.cancel(request)
        end
      end
    end,
  }
end

---@param buf integer
---@param text string
---@param encoding string
---@return string?
local decode = function(buf, text, encoding)
  if encoding ~= vim.o.encoding then
    local converted = vim.fn.iconv(text, encoding, vim.o.encoding)
    if text ~= "" and converted == "" then
      return
    end
    text = converted
  end
  if vim.startswith(text, UTF8_BOM) then
    text = string.sub(text, #UTF8_BOM + 1)
  end
  if vim.bo[buf].fileformat == "dos" and not vim.bo[buf].binary then
    text = string.gsub(text, DOS_EOF .. "$", "")
  end
  text = string.gsub(string.gsub(text, "\r\n", lib.LF), "\r", lib.LF)
  return text
end

---@param buf integer
---@param path string
---@param base? FsReconcileBase
---@return FsReconcileBase?
---@return "opaque"|"unstable"?
M.read_file = function(buf, path, base)
  local before, _, code = vim.uv.fs_stat(path)
  if not before then
    if code == "ENOENT" then
      return M.empty(buf)
    end
    return nil, M.READ.UNSTABLE
  elseif before.type ~= "file" or before.size > MAX_BYTES then
    return nil, M.READ.OPAQUE
  end

  local text = lib.npcall(vim.fn.readblob, path)
  if type(text) ~= "string" then
    return nil, M.READ.UNSTABLE
  elseif vim.fn.type(text) == vim.v.t_blob then
    return nil, M.READ.OPAQUE
  end

  local encoding = base and base.encoding or buffer_encoding(buf)
  text = decode(buf, text, encoding)
  local after = vim.uv.fs_stat(path)
  if not text then
    return nil, M.READ.OPAQUE
  elseif not M.same_version(before, after) then
    return nil, M.READ.UNSTABLE
  end
  local value = M.from_text(text)
  return { text = value.text, endofline = value.endofline, version = after, encoding = encoding }
end

---@param buf integer
---@param suffix string
---@param preserve? "readonly"|"fixendofline"
M.write = function(buf, suffix, preserve)
  local bo = vim.bo[buf]
  local previous = preserve and bo[preserve]
  if preserve == "fixendofline" then
    bo.fixendofline = false
  end
  local ok, err = pcall(function()
    vim.cmd("noautocmd silent write" .. suffix)
  end)
  if preserve then
    bo[preserve] = previous
  end
  assert(ok, err)
end

---@param buf integer
---@return FsReconcileBase base
---@return integer changedtick
---@return boolean confirmed
M.confirm_write = function(buf)
  local written = M.buffer(buf)
  ---@cast written FsReconcileWriteSnapshot
  written.encoding = buffer_encoding(buf)
  local observed = M.read_file(buf, vim.api.nvim_buf_get_name(buf), written)
  if observed and M.same_buffer(observed, written) then
    return observed, written.changedtick, true
  end
  return written, written.changedtick, false
end

return M
