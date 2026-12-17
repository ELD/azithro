local debug = require("config.debug")
local go = require("config.languages.go").debug
local tool_provider = debug.tool_provider()

local dependencies = {
  go.plugin,
  "theHamsta/nvim-dap-virtual-text",
  {
    "rcarriga/nvim-dap-ui",
    dependencies = { "nvim-neotest/nvim-nio" },
  },
}
if tool_provider == "mason" then
  table.insert(dependencies, 1, "jay-babu/mason-nvim-dap.nvim")
end

return {
  "mfussenegger/nvim-dap",
  -- ZPack's module auto-load lets Neotest's first require("dap") load this plugin.
  dependencies = dependencies,
  keys = {
    { "<leader>db", function() require("dap").toggle_breakpoint() end, desc = "DAP Toggle Breakpoint" },
    { "<leader>dB", function() require("dap").set_breakpoint(vim.fn.input("Breakpoint condition: ")) end, desc = "DAP Conditional Breakpoint" },
    { "<leader>dc", function() require("dap").continue() end, desc = "DAP Continue" },
    { "<leader>dp", "<cmd>DapNew<cr>", desc = "DAP Select Launch Configuration" },
    { "<leader>di", function() require("dap").step_into() end, desc = "DAP Step Into" },
    { "<leader>do", function() require("dap").step_over() end, desc = "DAP Step Over" },
    { "<leader>dO", function() require("dap").step_out() end, desc = "DAP Step Out" },
    { "<leader>dr", function() require("dap").repl.toggle() end, desc = "DAP REPL" },
    { "<leader>dl", function() require("dap").run_last() end, desc = "DAP Run Last" },
    { "<leader>dt", function() require("dap").terminate() end, desc = "DAP Terminate" },
    { "<leader>du", function() require("dapui").toggle() end, desc = "DAP UI" },
  },
  config = function()
    local dap = require("dap")
    local dapui = require("dapui")

    -- ZPack's require-first path uses :packadd! and skips DAP's command script.
    if not vim.api.nvim_get_commands({}).DapNew then
      vim.cmd.runtime("plugin/dap.lua")
    end

    if tool_provider == "mason" then
      require("mason-nvim-dap").setup({
        automatic_installation = false,
        handlers = {},
      })
    end

    dapui.setup()
    require("nvim-dap-virtual-text").setup()
    require(go.module).setup()

    dap.listeners.before.attach.dapui_config = dapui.open
    dap.listeners.before.launch.dapui_config = dapui.open
    dap.listeners.before.event_terminated.dapui_config = dapui.close
    dap.listeners.before.event_exited.dapui_config = dapui.close

    debug.setup_adapters(dap, tool_provider)

    for _, language in ipairs({ "javascript", "javascriptreact", "typescript", "typescriptreact" }) do
      dap.configurations[language] = {
        {
          type = "pwa-node",
          request = "launch",
          name = "Launch file",
          program = "${file}",
          cwd = "${workspaceFolder}",
          sourceMaps = true,
        },
        {
          type = "pwa-node",
          request = "attach",
          name = "Attach to process",
          processId = require("dap.utils").pick_process,
          cwd = "${workspaceFolder}",
          sourceMaps = true,
        },
      }
    end

    -- Rustaceanvim may already have populated Cargo-aware configurations.
    -- Keep those and append the manual fallback instead of replacing them.
    dap.configurations.rust = dap.configurations.rust or {}
    if not vim.tbl_contains(dap.configurations.rust, function(config)
      return config.name == "Launch executable"
    end, { predicate = true }) then
      table.insert(dap.configurations.rust, {
        name = "Launch executable",
        type = "codelldb",
        request = "launch",
        program = function()
          return vim.fn.input("Path to executable: ", vim.fn.getcwd() .. "/target/debug/", "file")
        end,
        cwd = "${workspaceFolder}",
        stopOnEntry = false,
      })
    end
  end,
}
