local servers = {
  "bashls", "cssls", "eslint", "gopls", "graphql", "html", "jsonls",
  "lua_ls", "marksman", "taplo", "yamlls",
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
local managed = { "rust_analyzer", "ts_ls" }
vim.list_extend(servers, managed)
table.sort(servers)

return {
  "mason-org/mason-lspconfig.nvim",
  opts = {
    automatic_enable = { exclude = managed },
    ensure_installed = servers,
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
