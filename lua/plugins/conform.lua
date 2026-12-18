local tools = require("config.tools")
local format = require("config.format")

local formatters = {}
for _, name in ipairs(tools.formatters) do
  formatters[name] = { command = function() return tools.command(name) end }
end

local by_ft = {
  go = require("config.languages.go").formatters,
  lua = { "stylua" },
  nix = { "nixfmt" },
  rust = { "rustfmt" },
  sh = { "shfmt" },
  toml = { "taplo" },
  zig = { "zigfmt" },
}
for _, ft in ipairs({
  "css", "graphql", "html", "javascript", "javascriptreact", "json", "jsonc",
  "markdown", "typescript", "typescriptreact", "yaml",
}) do
  by_ft[ft] = { "prettierd", "prettier", stop_after_first = true }
end

return {
  "stevearc/conform.nvim",
  event = { "BufReadPre", "BufNewFile" },
  keys = {
    { "<leader>uf", format.toggle_buffer, desc = "Toggle Buffer Format on Save" },
    { "<leader>uF", format.toggle_session, desc = "Toggle Session Format on Save" },
    { "<leader>cf", function() require("conform").format({ async = true, lsp_format = "fallback" }) end,
      mode = { "n", "x" }, desc = "Format Buffer/Selection" },
  },
  opts = {
    formatters = formatters,
    formatters_by_ft = by_ft,
    format_on_save = format.on_save,
  },
}
