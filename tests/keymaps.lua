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

local first = vim.api.nvim_get_current_buf()
keys(" wv wh")
assert(vim.fn.winnr("$") == 3)
keys(" we wx wx")
assert(vim.fn.winnr("$") == 1)
keys(" Tf")
assert(vim.fn.tabpagenr() == 2 and vim.api.nvim_get_current_buf() == first)
keys(" To")
local other = vim.api.nvim_get_current_buf()
keys(" Tp")
assert(vim.fn.tabpagenr() == 2)
keys("1 Tn")
assert(vim.fn.tabpagenr() == 1)
keys(" Tn Tx Tx")
assert(vim.fn.tabpagenr("$") == 1)
local last = vim.api.nvim_create_buf(true, false)
vim.api.nvim_set_current_buf(last)
keys("2 bp")
assert(vim.api.nvim_get_current_buf() == first)
keys(" bn")
assert(vim.api.nvim_get_current_buf() == other)
keys(" bn")
assert(vim.api.nvim_get_current_buf() == last)

local rows = {}
for i = 1, 150 do rows[i] = i % 10 == 0 and "target" or "line" end
vim.api.nvim_buf_set_lines(0, 0, -1, false, rows)
vim.fn.setreg("/", "target")
local function centered(input, row)
  keys(input)
  local middle = vim.fn.line("w0") + math.floor(vim.api.nvim_win_get_height(0) / 2)
  assert(vim.fn.line(".") == row and math.abs(middle - row) <= 1, input)
end
centered("50G2n", 70)
centered("N", 60)
centered("5<C-d>", 65)
centered("3<C-u>", 62)

vim.cmd.enew()
vim.bo.filetype = "lua"
vim.api.nvim_set_current_line("local a = (123)")
vim.api.nvim_win_set_cursor(0, { 1, 12 })
keys("<C-Space>")
assert(vim.fn.mode() == "v" and vim.fn.col("v") == 12 and vim.fn.col(".") == 14)
keys("<C-Space>")
assert(vim.fn.col("v") == 11 and vim.fn.col(".") == 15)
keys("<Esc>")
vim.cmd.enew()
vim.bo.filetype = "azithro_missing_parser"
vim.api.nvim_set_current_line("unparsed")
keys("<C-Space>")
assert(vim.fn.mode() == "n")
keys("vll<C-Space>")
assert(vim.fn.mode() == "v" and vim.fn.col("v") == 1 and vim.fn.col(".") == 3)
keys("<Esc>")

vim.cmd.enew()
local source = vim.api.nvim_get_current_buf()
keys("ifirst<Esc>")
keys("u")
keys("isecond<Esc>")
keys(" ut")
assert(vim.fn.winnr("$") == 2 and vim.b.nvim_is_undotree)
-- Let the bundled plugin finish its scheduled draw before closing the tree.
local drawn = false
vim.schedule(function() drawn = true end)
assert(vim.wait(500, function() return drawn end))
local branches = {}
for row = 1, vim.api.nvim_buf_line_count(0) do
  vim.api.nvim_win_set_cursor(0, { row, 0 })
  vim.cmd("doautocmd CursorMoved")
  branches[vim.api.nvim_buf_get_lines(source, 0, 1, false)[1]] = true
end
assert(branches.first and branches.second, "undo tree did not visit both branches")
keys(" ut")
assert(vim.fn.winnr("$") == 1 and vim.api.nvim_get_current_buf() == source)
print("tests/keymaps.lua: visual edits, registers, search, windows, tabs, buffers, syntax and undo passed")
