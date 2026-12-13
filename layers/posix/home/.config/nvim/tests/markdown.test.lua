local T = require "tests.lib"

if vim.env.NVIM_TEST_SITE then
  vim.opt.runtimepath:prepend(vim.env.NVIM_TEST_SITE)
end

local markdown = function(lines)
  vim.opt.runtimepath:prepend(vim.fs.joinpath(T.root, "after"))
  vim.cmd.filetype "plugin on"
  require "go.treesitter"
  vim.api.nvim_buf_set_lines(0, 0, -1, false, lines)
  vim.bo.filetype = "markdown"
  vim.treesitter.get_parser():parse(true)
end

T.test({ "Markdown resolves highlight queries for configured fence languages" }, function()
  local configured = vim.json.decode(table.concat(vim.fn.readfile(vim.fs.joinpath(T.root, "ts-languages.json")), "\n"))
  local errors = {}
  for _, lang in ipairs(configured.languages) do
    if vim.treesitter.language.add(lang) then
      local ok, err = pcall(vim.treesitter.query.get, lang, "highlights")
      if not ok then
        table.insert(errors, lang .. ": " .. tostring(err))
      end
    end
  end
  T.eq({}, errors)
end)

local captures = function(row, col)
  local groups, conceals = {}, {}
  local pos = { row - 1, col - 1 }
  local get = vim.treesitter.get_captures
  ---@diagnostic disable-next-line: deprecated
  local items = get and get(0, pos) or vim.treesitter.get_captures_at_pos(0, unpack(pos))
  for _, item in ipairs(items) do
    groups[item.lang .. "/" .. item.capture] = true
    local metadata = item.metadata
    local scoped = metadata[item.id] or {}
    local conceal = metadata.conceal or scoped.conceal or metadata.conceal_lines or scoped.conceal_lines
    if conceal then
      table.insert(conceals, conceal)
    end
  end
  return groups, conceals
end

T.test({ "Markdown highlights table cells and conceals only their borders" }, function()
  markdown {
    "`<text>`",
    "",
    "| Dog | Input |",
    "| :--- | :---: |",
    "| Pip | `<text>` |",
    "| Fern | **sit** |",
    "",
    "```markdown",
    "# Title",
    "**sit**",
    "```",
    "",
    "`<text>`",
  }
  for _, check in ipairs {
    { 1, 1, "markdown_inline/markup.raw", { "" } },
    { 3, 3, "markdown/markup.heading", {} },
    { 4, 4, "markdown/markup.table.separator", { "─" } },
    { 5, 1, "markdown/markup.table.separator", { "│" } },
    { 5, 9, "markdown_inline/markup.raw", {} },
    { 6, 10, "markdown_inline/markup.strong", {} },
    { 8, 1, "markdown/markup.raw.block", {} },
    { 8, 4, "markdown/label", {} },
    { 9, 1, "markdown/markup.heading.1", {} },
    { 10, 1, "markdown_inline/markup.strong", { "" } },
    { 11, 1, "markdown/markup.raw.block", {} },
    { 13, 1, "markdown_inline/markup.raw", { "" } },
  } do
    local groups, conceals = captures(check[1], check[2])
    T.eq(true, groups[check[3]], { check, groups })
    T.eq(check[4], conceals, check)
  end
end)

T.test({ "Markdown keeps every character visible in borderless table cells" }, function()
  local cell = "[Pip](https://example.org) &amp; <b> *dog*"
  markdown { "Dog | Input", "--- | ---", "Pip | " .. cell, "*Fern* | [Pip](https://example.org)" }
  for col = 7, 6 + #cell do
    local _, conceals = captures(3, col)
    T.eq({}, conceals, col)
  end
  T.eq(true, captures(3, 8)["markdown_inline/markup.link.label"])
  T.eq(true, captures(3, 13)["markdown_inline/markup.link.url"])
  T.eq(true, captures(3, 6 + #cell - 1)["markdown_inline/markup.italic"])
  for _, check in ipairs { { 1, "markdown_inline/markup.italic" }, { 11, "markdown_inline/markup.link.label" } } do
    local groups, conceals = captures(4, check[1])
    T.eq(true, groups[check[2]])
    T.eq({}, conceals)
  end
end)

T.test({ "Markdown updates inline conceal when a table becomes prose" }, function()
  markdown { "| Dog |", "| --- |", "| before **sit** after |" }
  local function check(expected)
    local groups, conceals = captures(3, 10)
    T.eq(true, groups["markdown_inline/markup.strong"])
    T.eq(expected, conceals)
  end
  check {}
  vim.api.nvim_buf_set_lines(0, 1, 2, false, { "" })
  vim.treesitter.get_parser():parse(true)
  check { "" }
  vim.api.nvim_buf_set_lines(0, 1, 2, false, { "| --- |" })
  vim.treesitter.get_parser():parse(true)
  check {}
end)

---@type [string, string, integer, string][]
local fences = {
  { "diff", "- In prose, `<text>` is inline code.", 5, "diff.minus" },
  { "lua", "local dog = 1", 13, "number" },
  { "python", "dog = 1", 7, "number" },
  { "javascript", "const dog = 1", 13, "number" },
  { "rust", "const DOG: i32 = 1;", 18, "number" },
  { "go", "package main\nconst dog = 1", 13, "number" },
  { "json", '{"dog":1}', 8, "number" },
  { "c", "int dog = 1;", 11, "number" },
}
for _, case in ipairs(fences) do
  local lang, code, column, group = unpack(case)
  if vim.treesitter.language.add(lang) then
    T.test({ "Markdown fence highlights " .. lang .. " and resumes prose" }, function()
      local lines = { "# Before", "", "```" .. lang }
      vim.list_extend(lines, vim.split(code, "\n", { plain = true }))
      local row = #lines
      vim.list_extend(lines, { "```", "", "# After" })
      markdown(lines)
      local groups = captures(row, column)
      T.eq(true, groups[lang .. "/" .. group], groups)
      T.eq(true, captures(#lines, 1)["markdown/markup.heading.1"])
    end)
  end
end
