local function run_suite()
  local neotest = require("neotest")
  -- IDs include both adapter and project root. Never let Neotest silently
  -- select the first adapter when several projects/frameworks are active.
  local adapters = vim.list_slice(neotest.state.adapter_ids())
  table.sort(adapters)
  if #adapters == 0 then
    vim.notify("No test suites discovered; open a test file and wait for discovery", vim.log.levels.INFO)
    return
  end
  local function run(adapter)
    if adapter then neotest.run.run({ suite = true, adapter = adapter }) end
  end
  if #adapters == 1 then
    run(adapters[1])
  else
    vim.ui.select(adapters, { prompt = "Test suite (adapter:project root): " }, run)
  end
end

return {
  "nvim-neotest/neotest",
  dependencies = {
    "antoinemadec/FixCursorHold.nvim",
    "fredrikaverpil/neotest-golang",
    "marilari88/neotest-vitest",
    "nvim-lua/plenary.nvim",
    "nvim-neotest/nvim-nio",
    "rouge8/neotest-rust",
  },
  keys = {
    { "<leader>tt", function() require("neotest").run.run() end, desc = "Test Nearest" },
    { "<leader>tf", function() require("neotest").run.run(vim.fn.expand("%")) end, desc = "Test File" },
    { "<leader>ta", run_suite, desc = "Test Suite (Select Project)" },
    { "<leader>tl", function() require("neotest").run.run_last() end, desc = "Test Run Last" },
    { "<leader>td", function() require("neotest").run.run({ strategy = "dap" }) end, desc = "Debug Nearest Test" },
    { "<leader>ts", function() require("neotest").summary.toggle() end, desc = "Test Summary" },
    { "<leader>to", function() require("neotest").output.open({ enter = true, auto_close = true }) end, desc = "Test Output" },
    { "<leader>tO", function() require("neotest").output_panel.toggle() end, desc = "Test Output Panel" },
    { "<leader>tw", function() require("neotest").watch.toggle(vim.fn.expand("%")) end, desc = "Test Watch File" },
    { "<leader>tS", function() require("neotest").run.stop() end, desc = "Test Stop" },
  },
  config = function()
    local rust = require("neotest-rust")
    -- The pinned adapter calls Plenary Job:sync() for Cargo metadata here.
    -- Neotest scans directories in fast-event callbacks, where vim.wait is
    -- forbidden. Schedule this filter onto the main loop before delegating.
    -- Copy the adapter so its shared upstream table stays untouched.
    local rust_adapter = vim.tbl_extend("force", rust, {
      filter_dir = function(...)
        require("nio").scheduler()
        return rust.filter_dir(...)
      end,
    })
    require("neotest").setup({
      adapters = {
        require("neotest-golang")({}),
        rust_adapter,
        require("neotest-vitest"),
      },
    })
  end,
}
