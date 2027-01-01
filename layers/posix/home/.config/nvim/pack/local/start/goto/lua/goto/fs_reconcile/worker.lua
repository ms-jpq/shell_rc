local hunks = require "goto.fs_reconcile.hunks"
local lib = require "goto.lib"
local queue = require "goto.queue"
local util = require "goto.fs_reconcile.util"

local M = {}

---@alias FsReconcileEvent
---| { type: "local", at: integer, changedtick: integer }
---| { type: "remote", at: integer }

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

local LOCAL_DELAY_MS = 3 * INTERVAL_MS
local REMOTE_DELAY_MS = 6 * INTERVAL_MS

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
    hunks.apply(buf, replacement, true)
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
  if not base or not active(worker) or util.unchanged(path, base) then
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

---@param worker FsReconcileWorker
local acknowledge = function(worker)
  local base, tick, confirmed = util.confirm_write(worker.buf)
  if active(worker) then
    worker.state.base = base
    worker.state.changedtick = tick
    worker.state.local_at = nil
    worker.handle.wake()
  end
  return confirmed
end

---@param worker FsReconcileWorker
---@param args vim.api.keyset.create_autocmd.callback_args
local manual_write = function(worker, args)
  local buf = worker.buf
  local path = vim.api.nvim_buf_get_name(buf)
  local own = vim.fn.resolve(args.match) == vim.fn.resolve(path)
  local name = vim.fn.fnameescape(args.match)
  local force, options = vim.v.cmdbang == 1, vim.v.cmdarg
  vim.cmd("doautocmd <nomodeline> BufWritePre " .. name)

  local overwrite = force
  if own and not force then
    overwrite = path ~= vim.api.nvim_buf_get_name(buf) or merge_before_write(worker, path)
  end
  local readonly = not force and vim.bo[buf].readonly
  local bang = (overwrite or readonly) and "!" or ""
  local target = own and "" or " " .. name
  util.write(buf, bang .. options .. target, readonly and "readonly" or nil)
  if own then
    acknowledge(worker)
  end
  vim.api.nvim_exec_autocmds("BufWritePost", { pattern = args.match })
end

---@param worker FsReconcileWorker
---@param observed FsReconcileBase
local autosave = function(worker, observed)
  local buf, state = worker.buf, worker.state
  local hooks = { buffer = buf, data = { fs_reconcile = true } }
  vim.api.nvim_exec_autocmds("BufWritePre", hooks)
  if not can_apply(worker, state, observed) then
    return false
  end

  util.write(buf, "! ++p", "fixendofline")
  if not acknowledge(worker) then
    vim.bo[buf].modified = true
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
    local delay = util.remaining(now, state.remote_at, REMOTE_DELAY_MS)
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
  local delay = state.local_at and util.remaining(vim.uv.hrtime(), state.local_at, LOCAL_DELAY_MS) or 0
  if delay > 0 then
    return delay
  end
  local ok = lib.npcall(vim.api.nvim_buf_call, buf, function()
    return autosave(worker, observed)
  end)
  if not ok then
    return LOCAL_DELAY_MS
  end
end

---@return FsReconcileWorker?
local start = function(buf, initial_path)
  ---@type QueueMpsc<FsReconcileEvent>
  local events = queue.mpsc()

  ---@type FsReconcileHandle
  ---@diagnostic disable-next-line: missing-fields
  local handle = {}
  ---@type FsReconcileWorker
  local worker = { buf = buf, events = events, state = util.new_state(buf, initial_path), handle = handle }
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
      worker.state = util.new_state(buf, path)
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
        manual_write(worker, args)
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
