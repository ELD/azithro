local go = require("config.languages.go")
local servers = {
  "bashls", "cssls", "eslint", go.server, "graphql", "html", "jsonls",
  "lua_ls", "marksman", "tailwindcss", "taplo", "yamlls", "zls",
}

if require("config.runtime").tool_provider == "nix" then
  return {
    "neovim/nvim-lspconfig",
    config = function()
      require("config.lsp")
      vim.lsp.enable(servers)
    end,
  }
end

-- Rustaceanvim and typescript-tools start these servers themselves.
local packages = vim.list_extend(vim.list_slice(servers), { "rust_analyzer", "ts_ls" })
table.sort(packages)

return {
  "mason-org/mason-lspconfig.nvim",
  opts = {
    automatic_enable = servers,
    ensure_installed = packages,
  },
  dependencies = {
    "neovim/nvim-lspconfig",
    { "mason-org/mason.nvim", opts = { PATH = "prepend" } },
  },
  config = function(_, opts)
    require("config.lsp")
    require("mason-lspconfig").setup(opts)
  end,
}
