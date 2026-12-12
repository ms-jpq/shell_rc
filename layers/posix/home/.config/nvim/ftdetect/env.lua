vim.filetype.add {
  extension = {
    var = "env",
  },
  pattern = {
    [".*/etc/default/.*"] = "env",
  },
}
