local format = require("config.format")
local spec = require("plugins.conform")
local on_save = spec.opts.format_on_save
for _, filetype in ipairs({
  "css", "graphql", "html", "javascript", "javascriptreact", "json", "jsonc",
  "markdown", "typescript", "typescriptreact", "yaml",
}) do
  local chain = spec.opts.formatters_by_ft[filetype]
  assert(chain and chain[1] == "prettierd" and chain[2] == "prettier" and chain.stop_after_first == true,
    "Prettier fallback chain missing for " .. filetype)
end

local first = vim.api.nvim_get_current_buf()
local second = vim.api.nvim_create_buf(true, false)
vim.notify = function() end

assert(on_save(first).lsp_format == "fallback")
vim.bo[second].filetype = "cpp"
assert(on_save(second).lsp_format == "never")
format.toggle_buffer(first)
assert(not on_save(first) and on_save(second))
format.toggle_session()
assert(not on_save(second) and not on_save(vim.api.nvim_create_buf(true, false)))

local formatted = false
package.loaded.conform = { format = function() formatted = true end }
for _, key in ipairs(spec.keys) do
  if key[1] == "<leader>cf" then key[2]() end
end
assert(formatted and not on_save(first), "manual formatting must bypass both switches")
format.toggle_session()
assert(not on_save(first) and on_save(second), "session toggle lost buffer exclusions")
