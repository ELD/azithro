-- Focused integration check with real Snacks and gopls. Use disposable HOME/XDG paths.
local api = vim.api
local hints = vim.lsp.inlay_hint
local snacks = assert(vim.env.NVIM_TEST_SNACKS_ROOT, "set NVIM_TEST_SNACKS_ROOT to a Snacks checkout")
local gopls = vim.fn.exepath("gopls")
assert(gopls ~= "" and vim.fn.executable("go") == 1, "gopls and Go are required")
vim.opt.rtp:prepend(vim.fn.getcwd())
vim.opt.rtp:prepend(snacks)
vim.g.mapleader = " "
require("config")
require("snacks")
require("plugins.snacks").init()
api.nvim_exec_autocmds("User", { pattern = "VeryLazy" })

local root = vim.fn.tempname()
vim.fn.mkdir(root, "p")
local function toggle(key)
  local mapping = vim.fn.maparg(" " .. key, "n", false, true)
  assert(mapping.callback, "missing toggle: " .. key)()
end
local function start(name, buf)
  local id = assert(vim.lsp.start({
    name = name,
    cmd = { gopls },
    root_dir = root,
    settings = { gopls = { hints = { assignVariableTypes = true } } },
  }, { bufnr = buf }))
  assert(vim.wait(15000, function()
    return #vim.lsp.get_clients({ bufnr = buf, id = id, method = "textDocument/inlayHint" }) > 0
  end), "gopls did not attach")
  return assert(vim.lsp.get_client_by_id(id))
end
local function expect_hints(buf)
  assert(vim.wait(15000, function()
    return #hints.get({ bufnr = buf }) > 0
  end), "expected gopls hints")
end
local function stop(client)
  client:stop()
  assert(vim.wait(5000, function() return not vim.lsp.get_client_by_id(client.id) end), "gopls did not stop")
end

local ok, err = xpcall(function()
  vim.fn.writefile({ "module example.org/hints", "", "go 1.23" }, root .. "/go.mod")
  for _, name in ipairs({ "one", "two" }) do
    vim.fn.writefile({ "package hints", "func " .. name .. "() { x := 42; _ = x }" }, root .. "/" .. name .. ".go")
  end
  vim.cmd.edit(vim.fn.fnameescape(root .. "/one.go"))
  local first, original = api.nvim_get_current_buf(), api.nvim_get_current_win()
  vim.cmd.vsplit()
  toggle("uw")
  assert(vim.wo.wrap and not vim.wo[original].wrap, "wrap crossed windows")
  local server = start("gopls", first)
  expect_hints(first)
  toggle("uh")
  api.nvim_set_current_win(original)
  assert(not hints.is_enabled({ bufnr = 0 }) and not vim.wo.wrap)
  vim.cmd.edit(vim.fn.fnameescape(root .. "/two.go"))
  local second = api.nvim_get_current_buf()
  assert(vim.lsp.buf_attach_client(second, server.id))
  expect_hints(second)
  local extra = start("gopls-second", first)
  assert(not hints.is_enabled({ bufnr = first }), "second attach reset the buffer override")
  stop(extra)
  stop(server)
  local restarted = start("gopls", first)
  assert(vim.lsp.buf_attach_client(second, restarted.id))
  expect_hints(second)
  assert(not hints.is_enabled({ bufnr = first }) and #hints.get({ bufnr = first }) == 0,
    "restart reset the buffer override")
  vim.cmd.wincmd("w")
  assert(api.nvim_get_current_buf() == first and vim.wo.wrap)
  toggle("uh")
  expect_hints(first)
  stop(restarted)
end, debug.traceback)
for _, client in ipairs(vim.lsp.get_clients()) do client:stop(true) end
vim.fn.delete(root, "rf")
if not ok then error(err) end
print("tests/inlay-hints.lua: split wrap, shared buffers, gopls hints, second attach and restart passed")
