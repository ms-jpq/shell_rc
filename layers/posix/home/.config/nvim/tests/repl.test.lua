local T = require "tests.lib"

local paths = function()
  local root = T.tempdir()
  local previous = vim.fn.getcwd()
  T.cleanup(function()
    vim.cmd.cd(previous)
  end)
  local target = vim.fs.joinpath(root, "target")
  assert(vim.fn.mkdir(target, "p") == 1)
  assert(vim.fn.writefile({ "dog" }, vim.fs.joinpath(target, "file")) == 0)
  assert(vim.uv.fs_symlink("target", vim.fs.joinpath(root, "relative"), { junction = false }))
  assert(vim.uv.fs_symlink(target, vim.fs.joinpath(root, "absolute"), { junction = false }))
  vim.cmd.cd(root)
  return vim.fn.getcwd(), target, require "goto.repl"
end

T.test({ "REPL retains the entered symlink path across cwd changes and alternate aliases" }, function()
  local root, target, repl = paths()
  vim.cmd.edit "relative/file"
  local relative = vim.fs.joinpath(root, "relative", "file")
  T.eq(relative, repl.buf_path(0))
  assert(vim.api.nvim_buf_get_name(0) ~= relative)
  vim.cmd.cd(target)
  T.eq(relative, repl.buf_path(0))
  vim.cmd.edit(vim.fs.joinpath(root, "absolute", "file"))
  T.eq(relative, repl.buf_path(0))
  vim.cmd.bwipeout()
  local absolute = vim.fs.joinpath(root, "absolute", "file")
  vim.cmd.edit(absolute)
  T.eq(absolute, repl.buf_path(0))
end)

for _, case in ipairs {
  { "characters", "gg0vll", "1:1-1:4", 1, 1 },
  { "reversed characters", "gg03lvhh", "1:2-1:5", 1, 1 },
  { "lines", "ggVj", "1:1-2:9", 1, 2 },
  { "block", "gg0<C-v>jl", "1:1-2:3", 1, 2 },
} do
  T.test({ "REPL exits Visual mode before reading " .. case[1] .. " bounds", isolate = true }, function()
    require "go.to"
    vim.cmd.edit(T.file { "dogs run", "dogs nap", "dogs eat" })
    vim.b.__repl_target__ = "dogs" .. string.char(31) .. "target"
    local captured
    T.patch(require "goto.async", "system", function(_, options)
      T.eq("n", vim.fn.mode())
      captured = options.env
      return { code = 0, stdout = "", stderr = "" }
    end)
    T.patch(vim, "notify", function() end)
    local getregionpos = vim.fn.getregionpos
    T.patch(vim.fn, "getregionpos", function(...)
      T.eq("n", vim.fn.mode())
      return getregionpos(...)
    end)
    vim.cmd.normal { args = { vim.keycode(case[2]) }, bang = true }
    vim.api.nvim_feedkeys(vim.keycode [[\w]], "xt", false)
    T.eventually(function()
      return captured ~= nil
    end)
    T.eq(case[3], captured.REPL_LOCATION)
    T.eq(tostring(case[4]), captured.REPL_SELECT_LO)
    T.eq(tostring(case[5]), captured.REPL_SELECT_HI)
  end)
end

T.test({ "REPL records paths for new files and updates them after a rename" }, function()
  local root, _, repl = paths()
  vim.cmd.edit "relative/new-file"
  T.eq(vim.fs.joinpath(root, "relative", "new-file"), repl.buf_path(0))
  vim.cmd.file "renamed"
  T.eq(vim.api.nvim_buf_get_name(0), repl.buf_path(0))
end)

for _, when in ipairs { "before submission", "during BufWritePre" } do
  T.test({ "REPL reconciles an external edit " .. when .. " before sending the selected line" }, function()
    require "go.to"
    local path = T.file { "dog", "separator", "base" }
    vim.cmd.edit(path)
    local sent
    vim.b.__repl_target__ = "dogs" .. string.char(31) .. "target"
    T.patch(require "goto.async", "system", function(_, opts)
      sent = { vim.fn.readfile(path), opts.env.REPL_LOCATION, opts.env.REPL_LINE_COUNT }
      return { code = 0, stdout = "", stderr = "" }
    end)
    vim.api.nvim_buf_set_lines(0, 2, 3, true, { "local" })
    vim.api.nvim_win_set_cursor(0, { 3, 0 })
    local edit = function()
      vim.fn.writefile({ "remote", "dog", "separator", "base" }, path)
    end
    if when == "during BufWritePre" then
      vim.api.nvim_create_autocmd("BufWritePre", { buffer = 0, once = true, callback = edit })
    else
      edit()
    end
    vim.cmd(when == "during BufWritePre" and "2,3Go repl" or "Go repl")
    T.eventually(function()
      return sent ~= nil
    end)
    local location = when == "during BufWritePre" and "3:1-4:6" or "4:1"
    T.eq({ { "remote", "dog", "separator", "local" }, location, "4" }, sent)
  end)
end

T.test({ "REPL force writes when the reconciler cannot read the file" }, function()
  require "go.to"
  local path = T.file { "before" }
  vim.cmd.edit(path)
  local util = require "goto.fs_reconcile.util"
  T.patch(util, "read_file", function()
    return nil, util.READ.OPAQUE
  end)
  vim.api.nvim_buf_set_lines(0, 0, -1, true, { "after" })
  vim.b.__repl_target__ = "dogs" .. string.char(31) .. "target"
  local sent
  T.patch(require "goto.async", "system", function()
    sent = vim.fn.readfile(path)
    return { code = 0, stdout = "", stderr = "" }
  end)
  vim.cmd [[Go repl]]
  T.eventually(function()
    return sent ~= nil
  end)
  T.eq({ "after" }, sent)
end)

T.test({ "REPL skips submission when the forced write fails" }, function()
  require "go.to"
  vim.cmd.edit(T.file { "before" })
  vim.bo.buftype = "acwrite"
  vim.api.nvim_buf_set_lines(0, 0, -1, true, { "after" })
  local warning, sent
  T.patch(vim, "notify", function(_, level)
    warning = level
  end)
  T.patch(require "goto.async", "system", function()
    sent = true
  end)
  vim.cmd [[Go repl]]
  T.eventually(function()
    return warning ~= nil
  end)
  T.eq(vim.log.levels.ERROR, warning)
  T.eq(nil, sent)
  T.eq(true, vim.bo.modified)
end)
