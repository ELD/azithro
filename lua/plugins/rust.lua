return {
  "mrcjkb/rustaceanvim",
  sem_version = "^6",
  ft = { "rust" },
  keys = {
    { "<leader>cm", "<cmd>RustLsp expandMacro<cr>", desc = "Expand Rust macro", ft = "rust" },
    { "<leader>ce", "<cmd>RustLsp explainError<cr>", desc = "Explain Rust error", ft = "rust" },
    { "<leader>cD", "<cmd>RustLsp renderDiagnostic<cr>", desc = "Render Rust diagnostic", ft = "rust" },
    { "<leader>cP", "<cmd>RustLsp parentModule<cr>", desc = "Go to parent Rust module", ft = "rust" },
    { "<leader>co", "<cmd>RustLsp openDocs<cr>", desc = "Open Rust documentation", ft = "rust" },
    { "<leader>cj", "<cmd>RustLsp joinLines<cr>", desc = "Join Rust lines", ft = "rust" },
    { "<leader>cK", "<cmd>RustLsp moveItem up<cr>", desc = "Move Rust item up", ft = "rust" },
    { "<leader>cJ", "<cmd>RustLsp moveItem down<cr>", desc = "Move Rust item down", ft = "rust" },
    { "<leader>ct", "<cmd>RustLsp testables<cr>", desc = "Choose Rust test", ft = "rust" },
    { "<leader>dR", "<cmd>RustLsp runnables<cr>", desc = "Rust Cargo Runnables", ft = "rust" },
    { "<leader>dD", "<cmd>RustLsp debuggables<cr>", desc = "Rust Cargo Debuggables", ft = "rust" },
  },
  init = function()
    vim.g.rustaceanvim = {
      tools = { code_actions = { ui_select_fallback = true } },
      dap = {
        -- RustLsp debuggables loads DAP on demand instead of on every attach.
        autoload_configurations = false,
        -- Rustaceanvim's own debug commands must use the same adapter as nvim-dap.
        adapter = require("config.runtime").tool_provider == "nix" and function()
          return require("config.debug").codelldb_adapter() or false
        end or nil,
      },
      server = {
        -- Rustaceanvim applies .vscode overrides to this table in place.
        settings = function(_, defaults)
          return vim.deepcopy(defaults)
        end,
        on_attach = function(_, buf)
          vim.keymap.set("n", "K", "<cmd>RustLsp hover actions<cr>",
            { buffer = buf, desc = "Rust hover actions" })
          vim.keymap.set("x", "K", function()
            if vim.fn.mode() == "v" then return "<cmd>RustLsp hover range<cr>" end
            return "<Plug>(AzithroMoveUp)"
          end, { buffer = buf, expr = true, desc = "Inspect Rust expression or move lines up" })
        end,
        default_settings = {
          ["rust-analyzer"] = {
            cargo = { features = "all" },
            check = { command = "clippy" },
            assist = { preferSelf = true },
            completion = {
              fullFunctionSignatures = { enable = true },
              hideDeprecated = true,
              termSearch = { enable = true },
            },
            diagnostics = { experimental = { enable = true } },
            imports = { granularity = { group = "module" }, prefix = "self" },
            inlayHints = {
              bindingModeHints = { enable = true },
              closureCaptureHints = { enable = true },
              closureReturnTypeHints = { enable = "with_block" },
              discriminantHints = { enable = "fieldless" },
              expressionAdjustmentHints = {
                enable = "always",
                mode = "prefix",
                hideOutsideUnsafe = true,
              },
              lifetimeElisionHints = { enable = "skip_trivial" },
              typeHints = { hideClosureInitialization = false },
            },
            procMacro = { enable = true },
          },
        },
      },
    }
  end,
}
