vim.filetype.add {
  extension = {
    tfstate = "json",
  },
  filename = {
    ["terraform.tfstate.backup"] = "json",
  },
}
