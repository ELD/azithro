local filetypes = { "javascript", "javascriptreact", "typescript", "typescriptreact" }

return {
  "pmizio/typescript-tools.nvim",
  dependencies = {
    "neovim/nvim-lspconfig",
    "nvim-lua/plenary.nvim",
  },
  ft = filetypes,
  opts = {
    settings = {
      expose_as_code_action = {
        "add_missing_imports",
        "fix_all",
        "organize_imports",
        "remove_unused",
      },
      tsserver_file_preferences = {
        includeInlayParameterNameHints = "literals",
        includeInlayFunctionParameterTypeHints = true,
        includeInlayFunctionLikeReturnTypeHints = true,
        includeInlayEnumMemberValueHints = true,
        includeCompletionsForImportStatements = true,
        includeCompletionsForModuleExports = true,
        quotePreference = "auto",
        allowIncompleteCompletions = false,
        allowRenameOfImportPath = true,
      },
    },
  },
  config = function(_, opts)
    if require("config.runtime").tool_provider == "mason" then
      opts = vim.deepcopy(opts)
      local server = require("config.tools").tsserver_path()
      assert(vim.fn.filereadable(server) == 1,
        "Mason TypeScript server is missing; install typescript-language-server in :Mason and restart Neovim")
      opts.settings.tsserver_path = server
    end
    -- typescript-tools c2f5910 calls client.request(...) without self.
    -- Neovim 0.13 removed that form. Bind only the plugin's client view.
    local utils = require("typescript-tools.utils")
    local get_client = utils.get_typescript_client
    utils.get_typescript_client = function(buf)
      local client = get_client(buf)
      if not client then return end
      local view = setmetatable({}, { __index = client })
      for _, method in ipairs({ "request", "request_sync" }) do
        view[method] = function(first, ...)
          if first == view then return client[method](client, ...) end
          return client[method](client, first, ...)
        end
      end
      return view
    end
    require("typescript-tools").setup(opts)
  end,
  keys = {
    { "<leader>co", "<cmd>TSToolsOrganizeImports<cr>", desc = "TS Organize Imports", ft = filetypes },
    { "<leader>cM", "<cmd>TSToolsAddMissingImports<cr>", desc = "TS Add Missing Imports", ft = filetypes },
    { "<leader>cu", "<cmd>TSToolsRemoveUnused<cr>", desc = "TS Remove Unused", ft = filetypes },
    { "<leader>cF", "<cmd>TSToolsFixAll<cr>", desc = "TS Fix All", ft = filetypes },
    -- The async path mistakes Neovim's second callback argument (context) for an error.
    { "<leader>cT", "<cmd>TSToolsRenameFile sync<cr>", desc = "TS Rename File", ft = filetypes },
  },
}
