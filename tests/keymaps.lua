vim.g.mapleader = " "
vim.o.shiftwidth = 2
vim.o.expandtab = true
vim.o.hidden = true
local clipboard = { { "kept" }, "v" }
local function copy(text, kind) clipboard = { text, kind } end
local function paste() return clipboard end
vim.g.clipboard = {
  name = "test",
  copy = { ["+"] = copy, ["*"] = copy },
  paste = { ["+"] = paste, ["*"] = paste },
}
vim.o.clipboard = "unnamedplus"
dofile("lua/config/keymaps.lua")

local function keys(input)
  vim.api.nvim_feedkeys(vim.keycode(input), "m", false)
  vim.cmd([[silent call feedkeys('', 'x')]])
  assert(vim.v.errmsg == "", vim.v.errmsg)
end

local function lines(expected)
  local actual = vim.api.nvim_buf_get_lines(0, 0, -1, false)
  assert(vim.deep_equal(actual, expected), vim.inspect(actual))
end

keys(" sr cp")
assert(vim.fn.getreg("+") == "kept", "empty buffer changed clipboard")
vim.api.nvim_buf_set_lines(0, 0, -1, false, { "a", "b", "c", "d", "e" })
keys("ggVj2J")
lines({ "c", "d", "a", "b", "e" })
assert(vim.fn.mode() == "V")
keys("o9K")
lines({ "a", "b", "c", "d", "e" })
keys("K2>")
lines({ "    a", "    b", "c", "d", "e" })
keys("<lt>")
lines({ "  a", "  b", "c", "d", "e" })
assert(vim.fn.mode() == "V")
keys("<Esc>")

vim.api.nvim_buf_set_lines(0, 0, -1, false, { "abcde", "two", "three", "four" })
keys("gg02x")
lines({ "cde", "two", "three", "four" })
keys('$X"ax')
assert(vim.fn.getreg("a") == "e")
keys("gg D2d")
lines({ "three", "four" })
keys("viw D")
lines({ "", "four" })
assert(vim.fn.getreg("+") == "kept")
keys("j0viwp")
lines({ "", "kept" })
vim.fn.setreg("a", "abc")
keys('0viw"a p')
lines({ "", "abc" })
assert(vim.fn.getreg("+") == "kept" and vim.fn.getreg("a") == "abc")

vim.api.nvim_buf_set_lines(0, 0, -1, false, { "cat catapult Cat", "cat" })
keys("gg0 srdog<CR>")
lines({ "dog catapult Cat", "dog" })
vim.api.nvim_buf_set_name(0, vim.env.HOME .. "/some file.lua")
keys(" cp")
assert(vim.fn.getreg("+") == "~/some file.lua")
keys('"b cp')
assert(vim.fn.getreg("b") == "~/some file.lua")

vim.bo.filetype = "azithro_missing_parser"
keys("gg0vll<C-Space>")
assert(vim.fn.mode() == "v" and vim.fn.col("v") == 1 and vim.fn.col(".") == 3)

keys("<Esc>")
require("config.lsp_keymaps")
local clients = {}
local get_clients = vim.lsp.get_clients
vim.lsp.get_clients = function() return clients end
local function attach(name)
  local id = #clients + 1
  clients[id] = { id = id, name = name, supports_method = function() return true end }
  vim.api.nvim_exec_autocmds("LspAttach", { group = "azithro_lsp", data = { client_id = id } })
end
attach("typescript-tools")
assert(vim.fn.maparg(" cE", "n") == "")
attach("eslint")
assert(vim.fn.maparg(" cE", "n", false, true).buffer == 1)
vim.api.nvim_exec_autocmds("LspDetach", { group = "azithro_lsp", data = { client_id = 2 } })
vim.lsp.get_clients = get_clients
assert(vim.fn.maparg(" cE", "n") == "")
