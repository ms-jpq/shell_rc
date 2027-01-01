local hunks = require "goto.fs_reconcile.hunks"
local lib = require "goto.lib"
local queue = require "goto.queue"
local util = require "goto.fs_reconcile.util"

local M = {}

---@alias FsReconcileEvent
---| { type: "local", at: integer, changedtick: integer }
---| { type: "remote", at: integer }

---@class FsReconcileState
---@field path string
---@field changedtick integer
---@field base? FsReconcileBase
---@field local_at? integer
---@field remote_at? integer

---@class FsReconcileHandle
---@field wake fun()
---@field close fun()
---@field retarget fun(path: string): boolean

---@class FsReconcileWorker
---@field buf integer
---@field events QueueMpsc<FsReconcileEvent>
---@field state FsReconcileState
---@field handle FsReconcileHandle

local TAG = "__fs_reconcile__"
local INTERVAL_MS = 99
local FLASH_SPAN = 200

local ns = vim.api.nvim_create_namespace "fs-reconcile"

local LOCAL_DELAY_MS = 3 * INTERVAL_MS
local REMOTE_DELAY_MS = 6 * INTERVAL_MS

---@param now integer
---@param at integer
---@param quiet integer
---@return integer
local remaining = function(now, at, quiet)
  return math.max(0, math.floor(quiet - lib.ns_to_ms(now - at)))
end

---@param buf integer
---@return FsReconcileHandle?
M.get = function(buf)
  if vim.api.nvim_buf_is_valid(buf) then
    return vim.b[buf][TAG]
  end
end

---@param worker FsReconcileWorker
local attached = function(worker)
  local current = M.get(worker.buf)
  return current and current.close == worker.handle.close
end

---@param worker FsReconcileWorker
local active = function(worker)
  return attached(worker) and vim.api.nvim_buf_get_name(worker.buf) == worker.state.path
end

local can_apply = function(worker, state, observed)
  return worker.state == state
    and active(worker)
    and vim.bo[worker.buf].modifiable
    and util.unchanged(state.path, observed)
end

---@param sync boolean
---@param worker FsReconcileWorker
---@param value FsReconcileSnapshot
---@param observed FsReconcileBase
---@param adopt boolean
local apply_observation = function(sync, worker, value, observed, adopt)
  local buf, state = worker.buf, worker.state
  local target = adopt and observed or hunks.merge(sync, state.base or util.empty(buf), value, observed)
  local replacement = not util.same_buffer(value, target) and hunks.plan(sync, value, target)
  if not can_apply(worker, state, observed) or value.changedtick ~= vim.api.nvim_buf_get_changedtick(buf) then
    worker.handle.wake()
    return false
  end
  if replacement then
    hunks.apply(buf, replacement, function(start, finish)
      vim.hl.range(buf, ns, "HighlightedyankRegion", { start, 0 }, { finish - 1, -1 }, { timeout = FLASH_SPAN })
    end)
  end
  vim.bo[buf].modified = not util.same_buffer(target, observed)
  if not sync then
    state.base = observed
    state.changedtick = vim.api.nvim_buf_get_changedtick(buf)
    if adopt then
      state.local_at = nil
    end
  end
  return true, (replacement or vim.bo[buf].modified) and 0 or nil
end

local merge_before_write = function(worker, path)
  local buf, base = worker.buf, worker.state.base
  if path ~= vim.api.nvim_buf_get_name(buf) then
    return true
  elseif not base or not active(worker) or util.unchanged(path, base) then
    return false
  end
  local disk, status = util.read_file(buf, path, base)
  assert(status ~= util.READ.UNSTABLE, "file changed while reading")
  if not disk or not disk.version then
    return false
  end
  assert(apply_observation(true, worker, util.buffer(buf), disk, false), "file changed while merging")
  return true
end

local native_write = function(buf, force, options, target, auto)
  local bo = vim.bo[buf]
  local readonly = not auto and vim.v.cmdbang == 0 and bo.readonly
  local fixendofline = bo.fixendofline
  if auto then
    bo.fixendofline = false
  end
  local bang = (force or readonly) and "!" or ""
  local ok, err = pcall(function()
    vim.cmd("noautocmd silent write" .. bang .. options .. target)
  end)
  if auto then
    bo.fixendofline = fixendofline
  elseif readonly then
    bo.readonly = true
  end
  assert(ok, err)
end

---@param worker FsReconcileWorker
---@param observed? FsReconcileBase
---@param args? vim.api.keyset.create_autocmd.callback_args
local write = function(worker, observed, args)
  local buf, state = worker.buf, worker.state
  local path = vim.api.nvim_buf_get_name(buf)
  local own = not args or vim.fn.resolve(args.match) == vim.fn.resolve(path)
  local hooks = args and { pattern = args.match } or { buffer = buf, data = { fs_reconcile = true } }
  local force = not args or vim.v.cmdbang == 1
  local options = args and vim.v.cmdarg or " ++p"
  local target = ""
  if args then
    local name = vim.fn.fnameescape(args.match)
    vim.cmd("doautocmd <nomodeline> BufWritePre " .. name)
    force = force or (own and merge_before_write(worker, path))
    target = own and "" or " " .. name
  else
    vim.api.nvim_exec_autocmds("BufWritePre", hooks)
    if not observed or not can_apply(worker, state, observed) then
      return false
    end
  end
  native_write(buf, force, options, target, observed ~= nil)
  if own then
    path = vim.api.nvim_buf_get_name(buf)
    local written = util.write_snapshot(buf)
    local after = util.confirm_write(buf, path, written)
    if observed and after == written then
      vim.bo[buf].modified = true
    end
    if active(worker) then
      worker.state.base = after
      worker.state.changedtick = written.changedtick
      worker.state.local_at = nil
      worker.handle.wake()
    end
  end
  vim.api.nvim_exec_autocmds("BufWritePost", hooks)
  return true
end

local resolve = function(state, value, observed, modified, now)
  local base = state.base
  local unchanged = base and util.same_buffer(base, observed)
  if unchanged then
    state.base = observed
  elseif base and util.same_identity(base.version, observed.version) then
    state.remote_at = state.remote_at or now
    local delay = remaining(now, state.remote_at, REMOTE_DELAY_MS)
    if delay > 0 then
      return "retry", delay
    end
  end
  state.remote_at = nil

  local same = util.same_buffer(value, observed)
  if same and unchanged and not modified then
    return "synced"
  elseif same or (not base and not modified and observed.version) or (base and util.same_buffer(value, base)) then
    return "adopt"
  elseif (not base and observed.version) or (base and not unchanged) then
    return "merge"
  end
  return "save"
end

---@param worker FsReconcileWorker
local reconcile = function(worker)
  local buf, state = worker.buf, worker.state
  if not vim.bo[buf].modifiable then
    return REMOTE_DELAY_MS
  end

  local value = util.buffer(buf)
  local now = vim.uv.hrtime()
  if value.changedtick ~= state.changedtick then
    state.changedtick = value.changedtick
    state.local_at = vim.bo[buf].modified and now or nil
    worker.handle.wake()
    return
  end

  local path, base = state.path, state.base
  local observed, status = util.read_file(buf, path, base)
  if not observed then
    if status == util.READ.UNSTABLE then
      return REMOTE_DELAY_MS
    end
    return
  end

  local action, sleep = resolve(state, value, observed, vim.bo[buf].modified, now)
  if action == "synced" then
    return
  elseif action == "retry" then
    return sleep
  elseif action == "adopt" or action == "merge" then
    if action == "merge" and base and base.version and not observed.version then
      return
    end
    local _, delay = apply_observation(false, worker, value, observed, action == "adopt")
    return delay
  end

  if vim.bo[buf].readonly then
    return
  end
  local delay = state.local_at and remaining(vim.uv.hrtime(), state.local_at, LOCAL_DELAY_MS) or 0
  if delay > 0 then
    return delay
  end
  local ok = lib.npcall(vim.api.nvim_buf_call, buf, function()
    return write(worker, observed)
  end)
  if not ok then
    return LOCAL_DELAY_MS
  end
end

---@return FsReconcileWorker?
local start = function(buf, initial_path)
  ---@type QueueMpsc<FsReconcileEvent>
  local events = queue.mpsc()
  local new_state = function(path)
    return {
      path = path,
      changedtick = vim.api.nvim_buf_get_changedtick(buf),
      local_at = vim.bo[buf].modified and vim.uv.hrtime() or nil,
    }
  end

  ---@type FsReconcileHandle
  ---@diagnostic disable-next-line: missing-fields
  local handle = {}
  ---@type FsReconcileWorker
  local worker = { buf = buf, events = events, state = new_state(initial_path), handle = handle }
  local poller

  handle.wake = function()
    events.send { type = "remote", at = vim.uv.hrtime() }
  end
  handle.close = function()
    if poller then
      poller.close()
      poller = nil
    end
    if attached(worker) then
      vim.b[buf][TAG] = nil
    end
    events.close()
  end
  handle.retarget = function(path)
    if poller and worker.state.path == path then
      return true
    end
    if poller then
      poller.close()
    end
    poller = util.poller(path, INTERVAL_MS, handle.wake)
    if not poller then
      handle.close()
      return false
    end
    if worker.state.path ~= path then
      worker.state = new_state(path)
    end
    handle.wake()
    return true
  end

  local changed = function(_, _, changedtick)
    if not attached(worker) then
      return true
    end
    events.send { type = "local", changedtick = changedtick, at = vim.uv.hrtime() }
  end
  if not handle.retarget(initial_path) then
    return
  end
  local listening = vim.api.nvim_buf_attach(buf, false, {
    on_changedtick = changed,
    on_lines = changed,
    on_detach = handle.close,
  })
  if listening then
    return worker
  end
  handle.close()
end

---@param worker FsReconcileWorker
local drive = function(worker)
  local buf, events = worker.buf, worker.events
  for event in events do
    local state = worker.state
    if event.type == "local" then
      if event.changedtick > state.changedtick then
        state.changedtick = event.changedtick
        state.local_at = event.at
      end
    elseif event.type == "remote" then
      state.remote_at = event.at
    end

    while events.empty() and active(worker) do
      if vim.bo[buf].buftype ~= "" then
        return
      end
      local delay = reconcile(worker)
      if not delay or not events.wait(delay) then
        break
      end
    end
  end
end

M.detach = function(buf)
  local handle = M.get(buf)
  if handle then
    handle.close()
  end
end

M.attach = function(buf)
  if not vim.api.nvim_buf_is_loaded(buf) then
    return
  end
  local path = vim.api.nvim_buf_get_name(buf)
  if vim.bo[buf].buftype ~= "" or path == "" then
    M.detach(buf)
    return
  end

  local current = M.get(buf)
  if current then
    vim.bo[buf].autoread = not current.retarget(path)
    return
  end

  local worker = start(buf, path)
  vim.bo[buf].autoread = not worker
  if not worker then
    return
  end
  vim.b[buf][TAG] = worker.handle
  lib.scope(function(defer)
    local id = vim.api.nvim_create_autocmd("BufWriteCmd", {
      group = lib.group,
      buffer = buf,
      nested = true,
      callback = function(args)
        write(worker, nil, args)
      end,
    })
    defer(function()
      pcall(vim.api.nvim_del_autocmd, id)
    end)
    defer(worker.handle.close)
    drive(worker)
  end)
end

return M
