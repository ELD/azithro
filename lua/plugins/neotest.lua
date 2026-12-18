local go = require("config.languages.go").test

local function run_suite(client)
  local neotest = require("neotest")
  -- Unlike the passive state tracker, this starts discovery on first use
  -- and omits projects whose tree contains no test files.
  local adapters = vim.list_slice(client:get_adapters())
  require("nio").scheduler()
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

-- Neotest assigns unmatched open test buffers to the directory being
-- scanned (initially cwd). Bind each adapter to its project instead.
local function scoped_adapter(adapter, marker, root)
  local rust = marker == "Cargo.toml"
  local workspace
  local function project_root()
    if not rust then return root end
    if not workspace then
      require("nio").scheduler()
      workspace = adapter.root(root)
    end
    return workspace
  end
  return vim.tbl_extend("force", adapter, {
    root = project_root,
    is_test_file = function(file)
      local dir = project_root()
      if not dir or not vim.startswith(file, dir .. "/") then return false end
      if not adapter.is_test_file(file) then return false end
      local owner = vim.fs.root(file, marker)
      if owner == root then return true end
      -- Another crate may belong to the same Cargo workspace.
      if not rust or not owner then return false end
      require("nio").scheduler()
      return adapter.root(owner) == dir
    end,
    filter_dir = function(name, relative, dir)
      if rust then
        -- Cargo metadata uses Job:sync(), which cannot run in a fast event.
        require("nio").scheduler()
      elseif vim.uv.fs_stat(vim.fs.joinpath(dir, relative, marker)) then
        return false -- Nested Go modules and JS packages own their tests.
      end
      return adapter.filter_dir(name, relative, dir)
    end,
  })
end

local function configure()
  local nio = require("nio")
  local golang
  local registered = {}

  local function register(buf)
    if vim.bo[buf].buftype ~= "" then return end
    local path = vim.api.nvim_buf_get_name(buf)
    local ext, name = vim.fn.fnamemodify(path, ":e"), vim.fs.basename(path)
    local marker
    if (ext == "go" or name == "go.mod") and vim.fn.executable("go") == 1 then
      -- The Go adapter's downward search can cache a shared parent without
      -- a go.mod, but its suite runner requires the module itself.
      marker = "go.mod"
    elseif (ext == "rs" or name == "Cargo.toml") and vim.fn.executable("cargo") == 1 then
      marker = "Cargo.toml"
    elseif ext == "ts" or ext == "tsx" or ext == "js" or ext == "jsx" or ext == "coffee" then
      marker = "package.json"
    else
      return
    end
    local real = vim.uv.fs_realpath(path)
    local root = real and vim.fs.root(real, marker)
    if not root then return end
    local key = marker .. ":" .. root
    if registered[key] then return end

    local adapter
    if marker == "go.mod" then
      golang = golang or require(go.module)({})
      adapter = golang
    elseif marker == "Cargo.toml" then
      adapter = require("neotest-rust")
    else
      adapter = require("neotest-vitest")
    end
    table.insert(require("neotest.config").adapters, scoped_adapter(adapter, marker, root))
    registered[key] = true
  end

  require("neotest").setup({
    adapters = {},
    consumers = {
      suites = function(client)
        return { run = nio.create(function() run_suite(client) end, 0) }
      end,
    },
  })
  for _, buf in ipairs(vim.api.nvim_list_bufs()) do
    if vim.api.nvim_buf_is_loaded(buf) then register(buf) end
  end
  vim.api.nvim_create_autocmd({ "BufAdd", "BufEnter", "BufWritePost" }, {
    group = vim.api.nvim_create_augroup("AzithroNeotest", { clear = true }),
    callback = function(event) register(event.buf) end,
  })
end

return {
  "nvim-neotest/neotest",
  dependencies = {
    "antoinemadec/FixCursorHold.nvim",
    go.plugin,
    "marilari88/neotest-vitest",
    "nvim-lua/plenary.nvim",
    "nvim-neotest/nvim-nio",
    "rouge8/neotest-rust",
  },
  keys = {
    { "<leader>tt", function() require("neotest").run.run() end, desc = "Test Nearest" },
    { "<leader>tf", function() require("neotest").run.run(vim.fn.expand("%:p")) end, desc = "Test File" },
    { "<leader>ta", function() require("neotest").suites.run() end, desc = "Test Suite (Select Project)" },
    { "<leader>tl", function() require("neotest").run.run_last() end, desc = "Test Run Last" },
    { "<leader>td", function() require("neotest").run.run({ strategy = "dap" }) end, desc = "Debug Nearest Test" },
    { "<leader>ts", function() require("neotest").summary.toggle() end, desc = "Test Summary" },
    { "<leader>to", function() require("neotest").output.open({ enter = true, auto_close = true }) end, desc = "Test Output" },
    { "<leader>tO", function() require("neotest").output_panel.toggle() end, desc = "Test Output Panel" },
    { "<leader>tw", function() require("neotest").watch.toggle(vim.fn.expand("%:p")) end, desc = "Test Watch File" },
    { "<leader>tW", function() require("neotest").watch.stop() end, desc = "Stop All Test Watches" },
    { "<leader>tS", function() require("neotest").run.stop() end, desc = "Test Stop" },
  },
  config = configure,
}
