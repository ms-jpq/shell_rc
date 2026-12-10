local async = require "goto.async"
local hunks = require "goto.fs_reconcile.hunks"
local lib = require "goto.lib"
local queue = require "goto.queue"
local util = require "goto.fs_reconcile.util"

local M = {}

---@class FsReconcilePendingWrite
---@field path string
---@field snapshot FsReconcileWriteSnapshot
---@field save_count integer

---@alias FsReconcileEvent
---| { type: "local", at: integer, changedtick: integer }
---| { type: "remote", at: integer }
---| { type: "rebind", path: string, at: integer }
---| { type: "retry", sleep: integer }
---| { type: "write", path: string, base: FsReconcileBase, changedtick: integer }

---@class FsReconcileState
---@field waiters (fun(saved: boolean))[]
---@field path string
---@field changedtick integer
---@field base? FsReconcileBase
---@field local_at? integer
---@field remote_at? integer
---@field watch? { path: string, poller: FsReconcilePoller }
---@field writing? FsReconcilePendingWrite
---
---@class FsReconcileWorker
---@field buf integer
---@field events QueueMpsc<FsReconcileEvent>
---@field state FsReconcileState
---@field dispatch FsReconcileDispatch

---@alias FsReconcileInput
---| FsReconcileEvent
---| { type: "wake" }
---| { type: "retarget", path: string }
---| { type: "close" }
---| { type: "finish_write" }
---| { type: "prepare_write", own: boolean }
---| { type: "changed", changedtick: integer }
---| { type: "flush", callback: fun(saved: boolean) }
---| { type: "finish_flush", saved: boolean }
---| { type: "observed", base: FsReconcileBase }
---| { type: "applied", base: FsReconcileBase, changedtick: integer, adopted: boolean }
---| { type: "settled" }
---| { type: "saved", written: FsReconcileWriteSnapshot, after?: FsReconcileBase }
---| { type: "buffer_changed", changedtick: integer, at: integer }

---@alias FsReconcileDispatch fun(input: FsReconcileInput): boolean?

local TAG = "__fs_reconcile__"
local INTERVAL_MS = 99
local FLASH_SPAN = 200

local ns = vim.api.nvim_create_namespace "fs-reconcile"

local LOCAL_DELAY_MS = 3 * INTERVAL_MS
local REMOTE_DELAY_MS = 6 * INTERVAL_MS

---@return FsReconcileEvent
local remote = function()
  return { type = "remote", at = vim.uv.hrtime() }
end

---@param sleep integer
---@return FsReconcileEvent
local retry = function(sleep)
  return { type = "retry", sleep = sleep }
end

---@param now integer
---@param at integer
---@param quiet integer
---@return integer
local remaining = function(now, at, quiet)
  return math.max(0, math.floor(quiet - lib.ns_to_ms(now - at)))
end

---@param buf integer
---@return FsReconcileDispatch?
M.get = function(buf)
  if vim.api.nvim_buf_is_valid(buf) then
    return vim.b[buf][TAG]
  end
end

---@param worker FsReconcileWorker
local attached = function(worker)
  return M.get(worker.buf) == worker.dispatch
end

---@param worker FsReconcileWorker
local active = function(worker)
  return attached(worker) and vim.api.nvim_buf_get_name(worker.buf) == worker.state.path
end

local write = function()
  local fixendofline = vim.bo.fixendofline
  vim.bo.fixendofline = false
  local ok, err = pcall(function()
    vim.cmd [[noautocmd silent write! ++p]]
  end)
  vim.bo.fixendofline = fixendofline
  assert(ok, err)
end

---@param worker FsReconcileWorker
---@param base FsReconcileBase
---@return { type: "saved", written: FsReconcileWriteSnapshot, after?: FsReconcileBase }?
local write_observed = function(worker, base)
  local buf = worker.buf
  vim.api.nvim_exec_autocmds("BufWritePre", { buffer = buf, data = { fs_reconcile = true } })
  if not active(worker) or not vim.bo[buf].modifiable or not util.unchanged(worker.state.path, base) then
    return
  end
  write()
  local written = util.write_snapshot(buf)
  local ok, after = pcall(util.confirm_write, buf, worker.state.path, written)
  if not ok then
    vim.notify(tostring(after), vim.log.levels.ERROR)
    return { type = "saved", written = written }
  end
  return { type = "saved", written = written, after = after }
end

---@param worker FsReconcileWorker
---@param value FsReconcileSnapshot
---@param target FsReconcileBuffer
---@param observed FsReconcileBase
local apply_observation = function(worker, value, target, observed)
  local buf, events, path = worker.buf, worker.events, worker.state.path
  local replacement = not util.same_buffer(value, target) and hunks.plan(value, target)
  if
    not active(worker)
    or not vim.bo[buf].modifiable
    or not util.unchanged(path, observed)
    or value.changedtick ~= vim.api.nvim_buf_get_changedtick(buf)
  then
    events.send(remote())
    return false
  end
  if replacement then
    hunks.apply(buf, replacement, function(start, finish)
      vim.hl.range(buf, ns, "HighlightedyankRegion", { start, 0 }, { finish - 1, -1 }, { timeout = FLASH_SPAN })
    end)
  end
  vim.bo[buf].modified = not util.same_buffer(target, observed)
  if replacement or vim.bo[buf].modified then
    events.send(retry(0))
  end
  return true
end

---@param worker FsReconcileWorker
---@param input FsReconcileInput
local function advance(worker, input)
  local buf, events, state = worker.buf, worker.events, worker.state
  if input.type == "wake" then
    events.send(remote())
    return
  elseif input.type == "flush" then
    table.insert(state.waiters, input.callback)
    events.send(retry(0))
    return
  elseif input.type == "finish_flush" then
    local pending = state.waiters
    state.waiters = {}
    for _, callback in pairs(pending) do
      lib.report(callback, input.saved)
    end
    return
  elseif input.type == "close" or input.type == "retarget" then
    local watch = state.watch
    if input.type == "retarget" and watch and watch.path == input.path then
      return true
    end
    if watch then
      state.watch = nil
      watch.poller.close()
    end
    if input.type == "retarget" then
      local poller = util.poller(input.path, INTERVAL_MS, function()
        events.send(remote())
      end)
      if poller then
        state.watch = { path = input.path, poller = poller }
        events.send { type = "rebind", path = input.path, at = vim.uv.hrtime() }
        return true
      end
    end
    if attached(worker) then
      vim.b[buf][TAG] = nil
    end
    events.close()
    return false
  elseif input.type == "changed" then
    if not attached(worker) then
      return true
    end
    local writing = state.writing
    if writing and vim.fn.undotree(buf).save_last == writing.save_count then
      writing.snapshot = util.write_snapshot(buf)
    end
    events.send { type = "local", changedtick = input.changedtick, at = vim.uv.hrtime() }
    return
  elseif input.type == "prepare_write" then
    advance(worker, { type = "finish_write" })
    if input.own then
      state.writing = {
        path = vim.api.nvim_buf_get_name(buf),
        snapshot = util.write_snapshot(buf),
        save_count = vim.fn.undotree(buf).save_last,
      }
      events.send(retry(0))
    else
      state.writing = nil
    end
    return
  elseif input.type == "finish_write" then
    local before = state.writing
    if not before then
      return false
    end
    local current = attached(worker) and before.path == vim.api.nvim_buf_get_name(buf)
    local committed = current and vim.fn.undotree(buf).save_last > before.save_count
    if current and not committed and vim.fn.state "x" ~= "" then
      return true
    end
    state.writing = nil
    if committed then
      events.send {
        type = "write",
        base = util.confirm_write(buf, before.path, before.snapshot),
        path = before.path,
        changedtick = vim.api.nvim_buf_get_changedtick(buf),
      }
    end
    return false
  elseif input.type == "observed" or input.type == "applied" then
    state.base = input.base
    if input.type == "applied" then
      state.changedtick = input.changedtick
      if input.adopted then
        state.local_at = nil
      end
    end
  elseif input.type == "saved" then
    local written, after = input.written, input.after
    state.changedtick = written.changedtick
    if active(worker) then
      state.base = after
      state.local_at = nil
      local flush_complete = #state.waiters > 0
        and after
        and after ~= written
        and util.unchanged(state.path, after)
        and not vim.bo[buf].modified
      if flush_complete then
        advance(worker, { type = "finish_flush", saved = true })
      end
      events.send(remote())
    end
  elseif input.type == "buffer_changed" then
    state.changedtick = input.changedtick
    state.local_at = vim.bo[buf].modified and input.at or nil
  elseif input.type == "local" then
    if input.changedtick > state.changedtick then
      state.changedtick = input.changedtick
      state.local_at = input.at
    end
  elseif input.type == "retry" then
    return events.wait(input.sleep)
  elseif input.type == "rebind" then
    if state.path ~= input.path then
      advance(worker, { type = "finish_flush", saved = false })
    end
    state.path = input.path
    state.base = nil
    state.remote_at = nil
    state.local_at = vim.bo[buf].modified and input.at or nil
    state.changedtick = vim.api.nvim_buf_get_changedtick(buf)
  elseif input.type == "write" then
    if input.path ~= state.path then
      return false
    end
    state.base = input.base
    state.changedtick = input.changedtick
    state.local_at = nil
  elseif input.type == "remote" then
    state.remote_at = input.at
  elseif input.type == "settled" then
    state.remote_at = nil
  else
    error("unhandled reconciliation input: " .. tostring(input.type))
  end
  return true
end

---@param worker FsReconcileWorker
local reconcile = function(worker)
  local buf, events, state = worker.buf, worker.events, worker.state
  if not vim.bo[buf].modifiable then
    advance(worker, { type = "finish_flush", saved = false })
    events.send(retry(REMOTE_DELAY_MS))
    return
  end

  local value = util.buffer(buf)
  local now = vim.uv.hrtime()
  if value.changedtick ~= state.changedtick then
    advance(worker, { type = "buffer_changed", changedtick = value.changedtick, at = now })
    events.send(remote())
    return
  end

  local path, base = state.path, state.base
  local observed, status = util.read_file(buf, path, base)
  local flushing = #state.waiters > 0
  local deleted_during_flush = flushing and observed and not observed.version and base and base.version
  if not observed or deleted_during_flush then
    advance(worker, { type = "finish_flush", saved = false })
    if status == util.READ.UNSTABLE then
      events.send(retry(REMOTE_DELAY_MS))
    end
    return
  end

  local same = util.same_buffer(value, observed)
  if not (flushing and same) then
    local unchanged = base and util.same_buffer(base, observed)
    if unchanged then
      advance(worker, { type = "observed", base = observed })
    elseif base and util.same_identity(base.version, observed.version) then
      local at = state.remote_at or now
      local delay = remaining(now, at, REMOTE_DELAY_MS)
      if delay > 0 then
        advance(worker, { type = "remote", at = at })
        events.send(retry(delay))
        return
      end
    end
    advance(worker, { type = "settled" })

    local modified = vim.bo[buf].modified
    if same and unchanged and not modified then
      return
    end
    local adopt = same
      or (not base and not modified and observed.version ~= nil)
      or (base ~= nil and util.same_buffer(value, base))
    local disk_changed = (not base and observed.version) or (base and not unchanged)
    if adopt or disk_changed then
      if not adopt and base and base.version and not observed.version then
        return
      end
      local target = adopt and observed or hunks.merge(base or util.empty(buf), value, observed)
      if apply_observation(worker, value, target, observed) then
        advance(
          worker,
          { type = "applied", base = observed, changedtick = vim.api.nvim_buf_get_changedtick(buf), adopted = adopt }
        )
      end
      return
    end
  end

  if not flushing then
    if vim.bo[buf].readonly then
      return
    end
    local delay = state.local_at and remaining(vim.uv.hrtime(), state.local_at, LOCAL_DELAY_MS) or 0
    if delay > 0 then
      events.send(retry(delay))
      return
    end
  end
  local ok, saved = pcall(vim.api.nvim_buf_call, buf, function()
    return write_observed(worker, observed)
  end)
  if not ok or not saved then
    if #state.waiters > 0 and util.unchanged(path, observed) then
      advance(worker, { type = "finish_flush", saved = false })
    end
    events.send(retry(LOCAL_DELAY_MS))
    return
  end
  if saved.after then
    lib.report(vim.api.nvim_buf_call, buf, function()
      if saved.after == saved.written then
        vim.bo[buf].modified = true
      end
      vim.api.nvim_exec_autocmds("BufWritePost", { buffer = buf, data = { fs_reconcile = true } })
    end)
  end
  advance(worker, saved)
end

---@param worker FsReconcileWorker
local start = function(worker)
  if not worker.dispatch { type = "retarget", path = worker.state.path } then
    return false
  end
  local changed = function(_, _, changedtick)
    return worker.dispatch { type = "changed", changedtick = changedtick }
  end
  local listening = vim.api.nvim_buf_attach(worker.buf, false, {
    on_changedtick = changed,
    on_lines = changed,
    on_detach = function()
      worker.dispatch { type = "close" }
    end,
  })
  if not listening then
    worker.dispatch { type = "close" }
  end
  return listening
end

---@param worker FsReconcileWorker
local run = function(worker)
  local buf, events = worker.buf, worker.events
  for event in events do
    local writing = worker.state.writing and advance(worker, { type = "finish_write" })
    if advance(worker, event) and events.empty() then
      if writing then
        events.send(retry(INTERVAL_MS))
      elseif vim.bo[buf].buftype ~= "" then
        break
      elseif active(worker) then
        reconcile(worker)
      end
    end
  end
end

M.detach = function(buf)
  local dispatch = M.get(buf)
  if dispatch then
    dispatch { type = "close" }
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
    vim.bo[buf].autoread = not current { type = "retarget", path = path }
    return
  end

  ---@type FsReconcileWorker
  ---@diagnostic disable-next-line: missing-fields
  local worker = { buf = buf, events = queue.mpsc() }

  worker.state = { path = path, changedtick = vim.api.nvim_buf_get_changedtick(buf), waiters = {} }

  worker.dispatch = function(input)
    return advance(worker, input)
  end
  local started = start(worker)
  vim.bo[buf].autoread = not started
  if not started then
    return
  end
  vim.b[buf][TAG] = worker.dispatch
  lib.scope(function(defer)
    defer(function()
      worker.dispatch { type = "finish_flush", saved = false }
    end)
    defer(function()
      worker.dispatch { type = "close" }
    end)
    run(worker)
  end)
end

---@param buf integer
---@return string? error
M.flush = function(buf)
  local dispatch = M.get(buf)
  if dispatch then
    local path = vim.api.nvim_buf_get_name(buf)
    local done = async.future()
    dispatch { type = "flush", callback = done.resolve }
    if done.await() or not vim.api.nvim_buf_is_loaded(buf) or vim.api.nvim_buf_get_name(buf) ~= path then
      return
    end
  end
  local ok, err = pcall(vim.api.nvim_buf_call, buf, function()
    vim.cmd [[silent write! ++p]]
  end)
  if not ok then
    return tostring(err)
  end
end

return M
