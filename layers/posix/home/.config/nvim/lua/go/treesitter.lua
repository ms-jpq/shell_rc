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
    elseif retry and vim.b[buf].ts_resume_after == retry then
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
      if buffer == nil then
        buffer = buf
      elseif buffer ~= buf then
        buffer = false
      end
      return false
    end,
    on_end = function()
      if not buffer then
        return
      end
      local t1 = vim.uv.hrtime()
      local active = vim.treesitter.highlighter.active[buffer]
      local retry = vim.b[buffer].ts_resume_after
      local was_slow = vim.b[buffer].ts_slow_redraw

      local over_budget = t1 - t0 >= redraw_budget
      local pause = active and over_budget and was_slow
      local resume = not active and not over_budget and retry and t1 >= retry

      if active and (was_slow or over_budget) then
        vim.b[buffer].ts_slow_redraw = over_budget and not was_slow
      end
      if pause or resume then
        toggle(buffer, active, retry)
      end
    end,
  })
end
