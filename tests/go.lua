vim.g.mapleader = " "
require("config.autocmds")
local root = vim.fn.tempname()
vim.fn.mkdir(root, "p")
root = assert(vim.uv.fs_realpath(root))
local module = root .. "/service"
vim.fn.mkdir(module .. "/api", "p")
vim.fn.writefile({}, root .. "/go.work")
vim.fn.writefile({}, module .. "/go.mod")
vim.cmd.edit(vim.fn.fnameescape(module .. "/api/server.go"))
vim.bo.filetype = "go"

local function press(key)
  vim.api.nvim_feedkeys(" G" .. key, "x", false)
  vim.api.nvim_feedkeys(vim.keycode("<Esc>"), "nx", false)
end

vim.api.nvim_set_current_line("Name string")
press("j")
assert(vim.api.nvim_get_current_line() == 'Name string `json:"name"`')
vim.snippet.stop()
press("e")
assert(vim.fn.getline(2) == "if err != nil {")
vim.snippet.stop()

local opened = {}
Snacks = { terminal = { open = function(cmd, opts)
  assert(opts.cwd == module, opts.cwd)
  table.insert(opened, cmd)
end } }
vim.fn.executable = function() return 1 end
press("c")
assert(vim.deep_equal(opened[1], { "go", "test", "-cover", "./..." }))
press("l")
assert(#opened == 1)
vim.fn.writefile({}, root .. "/.golangci.yaml")
press("l")
assert(opened[2][5] == root .. "/.golangci.yaml")
vim.cmd(vim.b.undo_ftplugin)
vim.bo.filetype = "lua"
assert(vim.fn.maparg(" Gc", "n") == "")
assert(vim.filetype.match({ filename = "page.gotmpl" }) == "gotmpl")
