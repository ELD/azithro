-- Optional real-Conform check, using an existing checkout read-only and a
-- temporary formatter/workspace. No plugin installation or network access.
local root = vim.fn.getcwd()
local plugin = assert(vim.env.NVIM_TEST_CONFORM_ROOT, "set NVIM_TEST_CONFORM_ROOT to a Conform checkout")
vim.opt.rtp:prepend(root)
vim.opt.rtp:prepend(plugin)
local uv = vim.uv or vim.loop
local temp = assert(uv.fs_mkdtemp(vim.fs.joinpath(uv.os_tmpdir(), "azithro-format-test-XXXXXX")))
local original_buffer = vim.api.nvim_get_current_buf()
local buffers = {}
local original_disabled = vim.g.azithro_autoformat_disabled

local ok, err = xpcall(function()
  local command = vim.fn.exepath("tr")
  assert(command ~= "", "tr is required for the fixture formatter")
  local opts = dofile(root .. "/lua/plugins/conform.lua").opts
  opts.formatters_by_ft = { lua = { "fixture" } }
  opts.formatters = {
    fixture = { command = command, args = { "[:lower:]", "[:upper:]" }, stdin = true },
  }
  local conform = require("conform")
  conform.setup(opts)
  local formatting = require("config.format")
  vim.g.azithro_autoformat_disabled = nil

  for index = 1, 2 do
    local bufnr = vim.api.nvim_create_buf(true, false)
    buffers[index] = bufnr
    vim.api.nvim_buf_set_name(bufnr, vim.fs.joinpath(temp, "fixture" .. index .. ".lua"))
    vim.bo[bufnr].filetype = "lua"
  end
  local first, second = unpack(buffers)
  local function save(bufnr, expected)
    vim.api.nvim_set_current_buf(bufnr)
    vim.api.nvim_buf_set_lines(bufnr, 0, -1, false, { "local value = 1" })
    vim.cmd("silent write")
    local actual = vim.api.nvim_buf_get_lines(bufnr, 0, -1, false)[1]
    assert(actual == expected, "unexpected save result: " .. actual)
    assert(vim.fn.readfile(vim.api.nvim_buf_get_name(bufnr))[1] == expected,
      "disk contents do not match format-on-save policy")
  end
  save(first, "LOCAL VALUE = 1")
  formatting.toggle_buffer(first)
  save(first, "local value = 1")
  save(second, "LOCAL VALUE = 1")
  formatting.toggle_session()
  save(second, "local value = 1")
  formatting.toggle_session()
  save(first, "local value = 1") -- buffer exclusion survived session re-enable
  save(second, "LOCAL VALUE = 1")

  -- The actual manual mapping must format even when both flags are disabled.
  formatting.toggle_session()
  vim.api.nvim_set_current_buf(first)
  for _, mapping in ipairs(dofile(root .. "/lua/plugins/conform.lua").keys) do
    if mapping[1] == "<leader>cf" then mapping[2]() end
  end
  assert(vim.wait(5000, function()
    return vim.api.nvim_buf_get_lines(first, 0, -1, false)[1] == "LOCAL VALUE = 1"
  end, 10), "explicit formatting did not run while automatic formatting was disabled")
  assert(#vim.lsp.get_clients({ bufnr = first }) == 0, "fixture unexpectedly attached an LSP")
end, debug.traceback)

vim.g.azithro_autoformat_disabled = original_disabled
vim.api.nvim_set_current_buf(original_buffer)
for _, bufnr in ipairs(buffers) do vim.api.nvim_buf_delete(bufnr, { force = true }) end
vim.fn.delete(temp, "rf")
if not ok then error(err) end
print("tests/formatting-integration.lua: real save events, file contents, toggle precedence and manual formatting passed")
