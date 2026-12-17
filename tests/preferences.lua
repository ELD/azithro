vim.env.XDG_STATE_HOME = vim.fn.tempname()
local prefs = require("config.preferences")
local api = vim.api
local toggles = {}

-- Capture Azithro's callbacks. Neovim owns the actual window and buffer state.
local function toggle(opts)
  return {
    opts = opts or {},
    map = function(_, lhs) toggles[lhs] = opts end,
  }
end
Snacks = { toggle = setmetatable({
  option = function() return toggle() end,
  inlay_hints = function() return toggle() end,
  indent = toggle,
}, { __call = function(_, opts) return toggle(opts) end }) }
local function flip(key)
  local control = assert(toggles["<leader>u" .. key])
  control.set(not control.get())
end

vim.o.background = "dark"
require("config")
prefs.setup_toggles()
flip("b")
vim.o.background = "dark"
prefs.restore_background()
assert(vim.o.background == "light", "temporary background replaced the saved choice")

local first = api.nvim_get_current_buf()
local original = api.nvim_get_current_win()
vim.cmd.split()
flip("l")
flip("L")
assert(not vim.wo.number and vim.wo[original].number and not vim.wo[original].relativenumber)
flip("l")
assert(vim.wo.number and not vim.wo.relativenumber)

flip("H")
assert(vim.lsp.inlay_hint.is_enabled({ bufnr = first }), "new-buffer default changed an existing buffer")
local second = api.nvim_create_buf(true, false)
api.nvim_set_current_buf(second)
assert(not vim.lsp.inlay_hint.is_enabled({ bufnr = second }))
flip("x")
flip("d")
assert(not vim.diagnostic.is_enabled({ bufnr = first }))
flip("d")
assert(vim.diagnostic.is_enabled({ bufnr = first }) and not vim.diagnostic.is_enabled({ bufnr = second }))
vim.cmd.bdelete(second)
assert(vim.diagnostic.is_enabled({ bufnr = second }), "deleted buffer retained its exclusion")
