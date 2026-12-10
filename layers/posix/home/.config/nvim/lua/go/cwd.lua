local async = require "goto.async"
local lib = require "goto.lib"

local alive = lib.generation "cwd"

local watch = function()
  local restore_dir = vim.fn.getcwd()

  while alive() do
    async.sleep(666)
    local current = vim.fn.getcwd()
    if restore_dir == "" then
      restore_dir = current
    elseif current == "" then
      vim.fn.mkdir(restore_dir, "p")
      vim.api.nvim_set_current_dir(restore_dir)
    end
  end
end

async(lib.report)(watch)
