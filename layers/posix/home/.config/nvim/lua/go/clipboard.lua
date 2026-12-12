local lib = require "goto.lib"
local osc52 = require "vim.ui.clipboard.osc52"

local tmux = vim.env.TMUX
local ssh = vim.env.SSH_TTY

local send = function(stdin, ...)
  vim.system({ ... }, { stdin = stdin })
end

local recv = function(text, ...)
  local sep = lib.buf_linefeed(0)
  local proc = vim.system({ ... }, { text = text }):wait()
  return vim.split(proc.stdout, sep, { plain = true })
end

local copy = function(lines)
  local sep = lib.buf_linefeed(0)
  local s = table.concat(lines, sep)

  if tmux then
    send(s, "tmux", "load-buffer", "-w", "--", "-")
  elseif ssh then
    osc52.copy "+" { s }
  elseif vim.fn.has [[mac]] == 1 then
    send(s, "pbcopy")
  elseif vim.fn.has [[unix]] == 1 then
    send(s, "wl-copy")
  end
end

local paste = function()
  if not ssh then
    if vim.fn.has [[mac]] == 1 then
      return recv(false, "pbpaste")
    elseif vim.fn.has [[unix]] == 1 then
      return recv(false, "wl-paste")
    elseif lib.is_win then
      local pwsh = {
        "powershell.exe",
        "-NoProfile",
        "-Command",
        "Get-Clipboard -Raw",
      }
      return recv(true, unpack(pwsh))
    end
  end
  if tmux then
    return recv(false, "tmux", "save-buffer", "-")
  end
  return {}
end

vim.opt.clipboard = "unnamedplus"
vim.g.clipboard = {
  name = "OSC 52",
  cache_enabled = true,
  copy = {
    ["+"] = copy,
    ["*"] = copy,
  },
  paste = {
    ["+"] = paste,
    ["*"] = paste,
  },
}

local undo_quoting = function(line)
  return vim.split(line, "\027%[27;5;106~", { plain = true })
end

vim.paste = (function(paste)
  return function(lines, p)
    local acc = vim.iter(lines):map(undo_quoting):flatten():totable()
    if vim.fn.pumvisible() == 1 then
      vim.cmd.stopinsert()
      vim.cmd.startinsert()
    end
    return paste(acc, p)
  end
end)(vim.paste)
