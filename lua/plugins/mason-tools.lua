local tools = require("config.tools")
local packages = vim.iter({ tools.formatters, tools.linters, tools.adapters }):flatten():totable()
table.sort(packages)

return {
  "WhoIsSethDaniel/mason-tool-installer.nvim",
  enabled = require("config.runtime").tool_provider == "mason",
  dependencies = { "mason-org/mason.nvim" },
  opts = {
    ensure_installed = packages,
    auto_update = false,
    run_on_start = false,
  },
}
