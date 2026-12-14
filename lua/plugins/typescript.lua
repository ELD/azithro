return {
  "pmizio/typescript-tools.nvim",
  dependencies = {
    "neovim/nvim-lspconfig",
    "nvim-lua/plenary.nvim",
  },
  ft = {
    "javascript",
    "javascriptreact",
    "typescript",
    "typescriptreact",
  },
  opts = {
    settings = {
      expose_as_code_action = {
        "add_missing_imports",
        "fix_all",
        "organize_imports",
        "remove_unused",
      },
      tsserver_file_preferences = {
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
    require("typescript-tools").setup(opts)
  end,
  keys = {
    { "<leader>co", "<cmd>TSToolsOrganizeImports<cr>", desc = "TS Organize Imports" },
    { "<leader>cM", "<cmd>TSToolsAddMissingImports<cr>", desc = "TS Add Missing Imports" },
    { "<leader>cu", "<cmd>TSToolsRemoveUnused<cr>", desc = "TS Remove Unused" },
    { "<leader>cF", "<cmd>TSToolsFixAll<cr>", desc = "TS Fix All" },
    { "<leader>cT", "<cmd>TSToolsRenameFile<cr>", desc = "TS Rename File" },
  },
}
