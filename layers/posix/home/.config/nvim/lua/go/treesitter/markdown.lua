local lib = require "goto.lib"

local hl_query = { name = "highlights", block = "markdown", inline = "markdown_inline" }

local read_highlight_query = function(lang)
  local files = vim.treesitter.query.get_files(lang, hl_query.name)
  return table.concat(vim.tbl_map(vim.fn.readblob, files), lib.LF)
end

do
  local highlights = read_highlight_query(hl_query.block)
    :gsub([[%(#set!%s*conceal%s*""%s*%)]], "")
    :gsub([[%(#set!%s*conceal_lines%s*""%s*%)]], "")
  vim.treesitter.query.set(hl_query.block, hl_query.name, highlights)
end

do
  local directive_name = "conceal-outside-table!"
  local inline = read_highlight_query(hl_query.inline):gsub([[%(#set!%s*conceal%s*"]], "(#" .. directive_name .. ' "')
  vim.treesitter.query.set(hl_query.inline, hl_query.name, inline)

  vim.treesitter.query.add_directive(directive_name, function(match, _, source, directive, metadata)
    local highlighter = vim.treesitter.highlighter.active[source]
    if highlighter then
      local _, nodes = next(match)
      local inline_node = unpack(assert(nodes))

      local range = { inline_node:range() }
      local tree = highlighter.tree
      if tree:lang() ~= hl_query.block or tree:children()[hl_query.block] then
        tree = tree:language_for_range(range)
        while tree and tree:lang() ~= hl_query.block do
          tree = tree:parent()
        end
      end
      local node = tree and tree:named_node_for_range(range)
      while node do
        if node:type() == "pipe_table_cell" then
          return
        end
        node = node:parent()
      end
    end
    metadata.conceal = directive[2]
  end, {})
end
