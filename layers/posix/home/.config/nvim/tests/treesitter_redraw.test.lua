local T = require "tests.lib"
local async = require "goto.async"

T.test({ "Tree-sitter stops only after repeated slow redraws attributable to one buffer" }, function()
  local provider
  local register = vim.api.nvim_set_decoration_provider
  T.patch(vim.api, "nvim_set_decoration_provider", function(ns, callbacks)
    if ns == vim.api.nvim_create_namespace "go.treesitter.redraw" then
      provider = callbacks
    else
      register(ns, callbacks)
    end
  end)
  require "go.treesitter"

  local buf = vim.api.nvim_get_current_buf()
  vim.bo.filetype = "lua"
  local other = vim.api.nvim_create_buf(false, true)
  vim.bo[other].filetype = "lua"
  local active = vim.treesitter.highlighter.active
  assert(active[buf])
  local now = 0
  T.patch(vim.uv, "hrtime", function()
    return now
  end)
  local redraw = function(ms, buffers)
    provider.on_start()
    for _, id in ipairs(buffers) do
      provider.on_win("win", 1, id)
    end
    now = now + ms * 1e6
    provider.on_end()
  end
  redraw(200, { buf, other, buf })
  T.eq(nil, vim.b[buf].ts_slow_redraw)
  redraw(200, { buf })
  redraw(99, { buf })
  redraw(100, { buf })
  async.scheduled()
  assert(active[buf])
  redraw(5, { other })
  redraw(200, { buf, buf })
  assert(active[buf])
  async.scheduled()
  T.eq(nil, active[buf])
  assert(active[other])
  redraw(5, { buf })
  async.scheduled()
  T.eq(nil, active[buf])
  redraw(600, { buf })
  async.scheduled()
  T.eq(nil, active[buf])
  redraw(5, { buf })
  async.scheduled()
  assert(active[buf])
  redraw(200, { buf })
  async.scheduled()
  assert(active[buf])
  vim.treesitter.stop(buf)
  redraw(5, { buf })
  async.scheduled()
  T.eq(nil, active[buf])
end)
