local lib = require "goto.lib"

vim.keymap.set({ "n" }, "<M-o>", "van", { remap = true })
vim.keymap.set({ "x", "o" }, "<M-o>", "an", { remap = true })
vim.keymap.set({ "x", "o" }, "<M-i>", "in", { remap = true })

vim.api.nvim_create_autocmd({ "FileType" }, {
  group = lib.group,
  callback = function(args)
    local parser = vim.treesitter.get_parser(args.buf)
    if parser then
      vim.treesitter.start(args.buf)
    end
  end,
})

do
  local ns = vim.api.nvim_create_namespace "go.treesitter.redraw"

  local redraw_budget = lib.ms_to_ns(100)
  local retry_delay = lib.ms_to_ns(500)

  local toggle = vim.schedule_wrap(function(buf, active, retry)
    if not vim.api.nvim_buf_is_loaded(buf) or vim.treesitter.highlighter.active[buf] ~= active then
      return
    end
    if active then
      vim.treesitter.stop(buf)
      vim.b[buf].ts_resume_after = vim.uv.hrtime() + retry_delay
    elseif vim.b[buf].ts_resume_after == retry then
      vim.b[buf].ts_resume_after = nil
      vim.treesitter.start(buf)
    end
  end)

  local buffer = nil
  local t0 = nil
  vim.api.nvim_set_decoration_provider(ns, {
    on_start = function()
      buffer = nil
      t0 = vim.uv.hrtime()
    end,
    on_win = function(_, _, buf)
      buffer = (buffer == nil or buffer == buf) and buf or false
      return false
    end,
    on_end = function()
      local buf = buffer
      if not buf then
        return
      end
      local active = vim.treesitter.highlighter.active[buf]
      local t1 = vim.uv.hrtime()
      local over_budget = t1 - t0 >= redraw_budget
      if active then
        local state = vim.b[buf]
        if state.ts_slow_redraw then
          state.ts_slow_redraw = nil
          if over_budget then
            toggle(buf, active)
          end
        elseif over_budget then
          state.ts_slow_redraw = true
        end
      elseif not over_budget then
        local retry = vim.b[buf].ts_resume_after
        if retry and t1 >= retry then
          toggle(buf, nil, retry)
        end
      end
    end,
  })
end
