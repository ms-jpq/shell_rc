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
  for _, item in ipairs(vim.treesitter.get_captures_at_pos(0, row - 1, col - 1)) do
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

T.test({ "Markdown table cells are plain and borders retain box drawing" }, function()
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
    { 4, 4, "markdown/markup.table.separator", { "─" } },
    { 5, 1, "markdown/markup.table.separator", { "│" } },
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
  for _, pos in ipairs { { 3, 3 }, { 5, 9 }, { 6, 10 } } do
    local groups, conceals = captures(unpack(pos))
    T.eq({}, groups, pos)
    T.eq({}, conceals, pos)
  end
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
