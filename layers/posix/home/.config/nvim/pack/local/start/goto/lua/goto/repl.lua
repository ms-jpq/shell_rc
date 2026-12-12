local async = require "goto.async"
local cmds = require "goto.commands"
local lib = require "goto.lib"
local worker = require "goto.fs_reconcile.worker"

local M = {}

local ns = vim.api.nvim_create_namespace "goto.repl.selection"
local exec = assert(unpack(vim.api.nvim_get_runtime_file("libexec/repl.sh", false)))

do
  local tag = "__goto_repl_path__"
  vim.api.nvim_create_autocmd({ "BufNewFile", "BufReadPre", "BufFilePost" }, {
    group = lib.group,
    callback = function(args)
      if args.event == "BufFilePost" or (args.file ~= "" and not vim.b[args.buf][tag]) then
        vim.b[args.buf][tag] = vim.fs.abspath(args.file)
      end
    end,
  })

  M.buf_path = function(buf)
    return vim.b[buf][tag] or vim.fs.abspath(vim.api.nvim_buf_get_name(buf))
  end
end

local position = function(buf, row, bytes)
  local lnum = math.min(row + 1, vim.api.nvim_buf_line_count(buf))
  local line = unpack(vim.api.nvim_buf_get_lines(buf, lnum - 1, lnum, true))
  local col = vim.fn.strchars(string.sub(line, 1, bytes)) + 1
  return lnum, string.format("%d:%d", lnum, col)
end

local selection = function(args)
  if not args or args.range == 0 then
    local row, col = unpack(vim.api.nvim_win_get_cursor(0))
    return { row - 1, col }
  end

  local first, last = vim.fn.getpos "'<", vim.fn.getpos "'>"
  if args.line1 ~= first[2] or args.line2 ~= last[2] then
    return { args.line1 - 1, 0, args.line2 - 1, -1 }
  end

  local region = vim.fn.getregionpos(first, last, { type = vim.fn.visualmode(), eol = true })
  local _, lo, col_lo = unpack(region[1][1])
  local _, hi, col_hi = unpack(region[#region][2])
  return { lo - 1, col_lo - 1, hi - 1, col_hi }
end

local with_extmark = function(buf, range, callback)
  return lib.scope(function(defer)
    local row, col, end_row, end_col = unpack(range)
    local mark = vim.api.nvim_buf_set_extmark(buf, ns, row, col, {
      end_row = end_row,
      end_col = end_col,
      end_right_gravity = end_row and true,
      strict = false,
    })
    defer(function()
      if vim.api.nvim_buf_is_valid(buf) then
        vim.api.nvim_buf_del_extmark(buf, ns, mark)
      end
    end)
    local path = vim.api.nvim_buf_get_name(buf)
    if callback(buf) or not vim.api.nvim_buf_is_loaded(buf) or vim.api.nvim_buf_get_name(buf) ~= path then
      return
    end
    local r, c, details = unpack(vim.api.nvim_buf_get_extmark_by_id(buf, ns, mark, { details = true }))
    if details then
      local lo, start = position(buf, r, c)
      if details.end_row then
        local hi, finish = position(buf, details.end_row, details.end_col)
        return { lo, hi, start .. "-" .. finish }
      end
      return { lo, lo, start }
    end
  end)
end

local metadata = function(buf, lo, hi, location)
  local filename = M.buf_path(buf)
  local paths = vim.iter(vim.fs.parents(filename)):totable()
  table.remove(paths)

  return {
    REPL_ANCESTOR_PATHS = table.concat(paths, ":"),
    REPL_LOCATION = location,
    REPL_FILE_NAME = filename,
    REPL_IFS = lib.US,
    REPL_LINE_COUNT = tostring(vim.api.nvim_buf_line_count(buf)),
    REPL_PARENT_PATH = vim.fs.dirname(filename),
    REPL_PRETTY_NAME = vim.fn.fnamemodify(filename, [[:~]]),
    REPL_SELECT_HI = tostring(hi),
    REPL_SELECT_LO = tostring(lo),
  }
end

local run_script = function(env)
  local proc = async.system({ exec }, { env = env })
  async.scheduled()
  return proc
end

---@param buf integer
---@param all? boolean
---@param env table<string, string>
local pick = function(buf, all, env)
  local target = vim.b[buf].__repl_target__
  if not all and target and string.find(target, lib.US, 1, true) then
    return target
  end

  env.REPL_TARGET = all and "*" or ""
  local proc = run_script(env)
  if proc.code ~= 0 or proc.stderr ~= "" then
    vim.notify(proc.stderr .. proc.stdout, vim.log.levels.ERROR)
    return
  end
  if proc.stdout == "" then
    vim.notify([[🚫]], vim.log.levels.ERROR)
    return
  end

  local choices = vim.split(proc.stdout, "\0", { plain = true, trimempty = true })
  if #choices == 0 then
    return nil
  end
  target = async.ui.select(choices, {
    format_item = function(choice)
      local line = string.gsub(choice, "^[^" .. lib.US .. "]*" .. lib.US, "")
      return string.gsub(line, lib.US, " ")
    end,
  })
  vim.b[buf].__repl_target__ = target
  return target
end

---@param all? boolean
---@return fun()
local run_repl = function(all)
  return async(function(args)
    local buf = vim.api.nvim_get_current_buf()
    local buftype = vim.bo[buf].buftype
    if vim.api.nvim_buf_get_name(buf) == "" or (buftype ~= "" and buftype ~= "acwrite") then
      return
    end
    local range = with_extmark(buf, selection(args), worker.flush)
    if not range then
      vim.notify([[🚫]], vim.log.levels.ERROR)
      return
    end
    local env = metadata(buf, unpack(range))

    local target = pick(buf, all, env)
    if not target or not vim.api.nvim_buf_is_loaded(buf) then
      return
    end

    local lo, hi = unpack(range)
    vim.hl.range(buf, ns, "HighlightedyankRegion", { lo - 1, 0 }, { hi - 1, -1 }, { timeout = 200 })
    env.REPL_TARGET = target
    local proc = run_script(env)
    vim.notify(proc.stdout, vim.log.levels.INFO)
    vim.notify(proc.stderr, vim.log.levels.ERROR)
  end)
end

local clear = function()
  vim.b.__repl_target__ = nil
end

cmds.register {
  repl = run_repl(false),
  ["repl-all"] = run_repl(true),
  ["repl-clear"] = clear,
}

return M
