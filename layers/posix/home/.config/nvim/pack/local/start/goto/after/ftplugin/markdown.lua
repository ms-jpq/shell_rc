local autocmd = require "goto.autocmd"

do
  local enter = autocmd.buf_win({ buffer = 0 }, function()
    vim.wo.winhighlight = "Conceal:None"
  end, function()
    vim.wo.winhighlight = ""
  end)

  enter()
end

do
  local ns = vim.api.nvim_create_namespace "goto.markdown.reply"
  local rules = {
    { "@comment", [[^\s*>[ \t]*\zs|.*$]] },
    { "@comment.todo", [[^\s*>[ \t]*|[ \t]*>>>]] },
    { "@comment.todo", [[^\s*\zs>\ze[ \t]*|[ \t]*>>>]], "┃" },
    { "@comment.todo", [[^\s*>[ \t]*\zs|\ze[ \t]*>>>]], "┇" },
  }

  vim.api.nvim_set_decoration_provider(ns, {
    on_win = function(_, _, buf)
      return vim.bo[buf].filetype == "markdown"
    end,
    on_range = function(_, _, buf, first, _, last, end_col)
      local last_line = last + (end_col > 0 and 1 or 0)
      for priority, rule in ipairs(rules) do
        local group, pattern, glyph = unpack(rule)
        ---@type { lnum: integer, byteidx: integer, text: string }[]
        local matches = vim.fn.matchbufline(buf, pattern, first + 1, last_line)

        for _, match in ipairs(matches) do
          vim.api.nvim_buf_set_extmark(buf, ns, match.lnum - 1, match.byteidx, {
            end_col = match.byteidx + #match.text,
            hl_group = group,
            conceal = glyph,
            priority = vim.hl.priorities.user + priority,
            ephemeral = true,
          })
        end
      end
    end,
  })
end
