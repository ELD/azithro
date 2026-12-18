local rust_plugin = require("plugins.rust")
rust_plugin.init()
local rust = vim.g.rustaceanvim
local server = rust.server

assert(rust.dap.autoload_configurations == false,
  "Cargo targets must stay in Rustaceanvim's debuggables picker")
local rust_keys = {}
for _, key in ipairs(rust_plugin.keys) do
  rust_keys[key[1]] = key[2]
end
assert(rust_keys["<leader>dD"] == "<cmd>RustLsp debuggables<cr>",
  "Rust debug mapping must use Rustaceanvim's Cargo picker")

-- Rustaceanvim mutates the evaluated settings when it reads workspace JSON.
local first = server.settings("/first", server.default_settings)
first["rust-analyzer"].cargo.features = { "postgres" }
local second = server.settings("/second", server.default_settings)
assert(second["rust-analyzer"].cargo.features == "all")

vim.g.mapleader = " "
require("config.keymaps")
require("config.lsp_keymaps")
vim.bo.filetype = "rust"
local buf = vim.api.nvim_get_current_buf()
server.on_attach({}, buf)
local get_clients = vim.lsp.get_clients
vim.lsp.get_clients = function()
  return { { id = 2, supports_method = function(_, method)
    return method == "textDocument/hover" or method == "textDocument/codeAction"
  end } }
end
vim.api.nvim_exec_autocmds("LspAttach", {
  group = "azithro_lsp",
  buffer = buf,
  data = { client_id = 2 },
})
vim.lsp.get_clients = get_clients
assert(vim.fn.maparg("K", "n"):find("RustLsp hover actions", 1, true))
local action, mode
vim.api.nvim_buf_create_user_command(buf, "RustLsp", function(opts)
  action, mode = opts, vim.fn.mode()
end, { nargs = "+", range = true })
local function keys(input)
  vim.api.nvim_feedkeys(vim.keycode(input), "mx", false)
  assert(vim.v.errmsg == "", vim.v.errmsg)
end
vim.api.nvim_buf_set_lines(buf, 0, -1, false, { "one", "two", "three" })
keys("ggviwK")
assert(action.args == "hover range" and mode == "v")
keys("<Esc>GVK<Esc>")
assert(vim.api.nvim_buf_get_lines(buf, 1, 2, false)[1] == "three")
keys("gg ca")
assert(action.args == "codeAction" and action.range == 0)
keys("GVk ca")
assert(action.args == "codeAction" and action.line1 == 2 and action.line2 == 3)
vim.cmd("enew!")
assert(not vim.fn.maparg("K", "n"):find("RustLsp", 1, true))
