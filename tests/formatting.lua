package.path = "./lua/?.lua;./lua/?/init.lua;" .. package.path

local formatting = require("config.format")
local spec = dofile("lua/plugins/conform.lua")
local old_disabled = vim.g.azithro_autoformat_disabled
local old_notify = vim.notify
local old_conform = package.loaded.conform
local old_buffer = vim.api.nvim_get_current_buf()
local buffers, notices = {}, {}

local function mapping(lhs)
  for _, key in ipairs(spec.keys) do
    if key[1] == lhs then return key end
  end
  error("missing mapping: " .. lhs)
end

local ok, err = xpcall(function()
  vim.g.azithro_autoformat_disabled = nil
  vim.notify = function(message) notices[#notices + 1] = message end
  for _ = 1, 2 do buffers[#buffers + 1] = vim.api.nvim_create_buf(false, true) end
  local first, second = unpack(buffers)
  vim.api.nvim_set_current_buf(first)
  vim.bo[first].filetype = "go"
  vim.bo[second].filetype = "lua"
  for _, bufnr in ipairs(buffers) do
    assert(formatting.enabled(bufnr), "format-on-save must default on")
    local options = spec.opts.format_on_save(bufnr)
    assert(options.async == false and options.timeout_ms == 1000 and options.lsp_format == "fallback")
  end

  mapping("<leader>uf")[2]()
  assert(not formatting.enabled(first) and formatting.enabled(second), "buffer toggle leaked")
  assert(spec.opts.format_on_save(first) == nil and spec.opts.format_on_save(second) ~= nil)
  mapping("<leader>uF")[2]()
  assert(not formatting.enabled(first) and not formatting.enabled(second))
  assert(spec.opts.format_on_save(second) == nil)

  -- Buffer preferences remain independent while the session is disabled.
  mapping("<leader>uf")[2]()
  assert(not vim.b[first].azithro_autoformat_disabled and not formatting.enabled(first))
  assert(notices[#notices]:find("session disabled", 1, true))
  formatting.toggle_buffer(second)
  mapping("<leader>uF")[2]()
  assert(formatting.enabled(first) and not formatting.enabled(second), "session enable reset buffer exclusions")
  formatting.toggle_buffer(second)
  assert(formatting.enabled(second))

  -- New buffers inherit the session policy, not another buffer's preference.
  formatting.toggle_session()
  local third = vim.api.nvim_create_buf(false, true)
  buffers[#buffers + 1] = third
  assert(not formatting.enabled(third))
  formatting.toggle_session()
  assert(formatting.enabled(third))
  vim.bo[first].filetype = "c"
  assert(spec.opts.format_on_save(first).lsp_format == "never")
  vim.bo[first].filetype = "cpp"
  assert(spec.opts.format_on_save(first).lsp_format == "never")

  -- Explicit formatting bypasses both flags and does not require an LSP.
  formatting.toggle_session()
  formatting.toggle_buffer(first)
  local calls = {}
  package.loaded.conform = { format = function(options) calls[#calls + 1] = options end }
  local manual = mapping("<leader>cf")
  assert(vim.deep_equal(manual.mode, { "n", "x" }))
  manual[2]()
  assert(#calls == 1 and calls[1].async == true and calls[1].lsp_format == "fallback")
  assert(spec.opts.format_on_save(first) == nil, "manual formatting changed automatic policy")
end, debug.traceback)

vim.g.azithro_autoformat_disabled = old_disabled
vim.notify = old_notify
package.loaded.conform = old_conform
vim.api.nvim_set_current_buf(old_buffer)
for _, bufnr in ipairs(buffers) do vim.api.nvim_buf_delete(bufnr, { force = true }) end
if not ok then error(err) end
print("tests/formatting.lua: defaults, buffer/session precedence, mappings and explicit formatting passed")
