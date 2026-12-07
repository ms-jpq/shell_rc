local lib = require "goto.lib"

if vim.g.markdown_queries_loaded then
  return
end

local query_string = function(name)
  local files = vim.treesitter.query.get_files("markdown", name)
  local lines = vim.iter(files):map(vim.fn.readfile):flatten():totable()
  return table.concat(lines, lib.LF)
end

do
  local injections = string.gsub(query_string "injections", "%(pipe_table_cell%)", "")
  vim.treesitter.query.set("markdown", "injections", injections)
end

do
  local highlights = query_string "highlights"
  highlights = string.gsub(highlights, "%(pipe_table_header%s+%(pipe_table_cell%)%s+@markup%.heading%)", "")
  highlights = string.gsub(highlights, '%(#set! conceal ""%)', "")
  highlights = string.gsub(highlights, '%(#set! conceal_lines ""%)', "")
  vim.treesitter.query.set("markdown", "highlights", highlights)
end

vim.g.markdown_queries_loaded = true
