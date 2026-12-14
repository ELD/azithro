-- Focused real-Neotest consumer check. Existing plugin checkouts are read-only
-- inputs; adapter/client fixtures do not discover files or execute tests/DAP.
local plugins = assert(vim.env.NVIM_TEST_PLUGIN_ROOT, "set NVIM_TEST_PLUGIN_ROOT to a directory containing plugin checkouts")
for _, name in ipairs({ "neotest", "nvim-nio", "plenary.nvim" }) do
  vim.opt.rtp:prepend(vim.fs.joinpath(plugins, name))
end
require("neotest.config").setup({})

local calls, notices = {}, {}
local original_notify, original_select = vim.notify, vim.ui.select
local original_neotest = package.loaded.neotest
local ids = { "neotest-golang:/mono/go", "neotest-rust:/mono/rust", "neotest-vitest:/mono/web" }
local selected, available = nil, true
local trees = {}
for _, id in ipairs(ids) do
  local root = id:match("^[^:]+:(.*)$")
  trees[id] = { data = function() return { id = root, type = "dir" } end }
end
local client = {
  get_adapters = function() error("suite must explicitly select its adapter") end,
  get_position = function(_, position_id, args)
    if not available then return nil end
    local tree = assert(trees[args.adapter], "unknown adapter")
    assert(position_id == nil or position_id == tree:data().id, "rerun changed its target")
    return tree, args.adapter
  end,
  run_tree = function(_, tree, args)
    calls[#calls + 1] = { id = tree:data().id, args = vim.deepcopy(args) }
  end,
}
local run = require("neotest.consumers.run")(client)
local spec = dofile("lua/plugins/neotest.lua")
local function invoke(lhs)
  for _, key in ipairs(spec.keys) do
    if key[1] == lhs then key[2](); return end
  end
  error("missing mapping: " .. lhs)
end
local function wait_for(predicate)
  assert(vim.wait(3000, predicate, 10), "timed out waiting for native Neotest consumer")
end

local ok, err = xpcall(function()
  vim.notify = function(message) notices[#notices + 1] = message end
  vim.ui.select = function(items, _, callback)
    assert(vim.tbl_contains(items, selected))
    callback(selected)
  end
  package.loaded.neotest = { run = run, state = { adapter_ids = function() return ids end } }
  invoke("<leader>tl")
  wait_for(function() return notices[#notices] == "No tests run yet" end)
  assert(#calls == 0)

  for _, adapter in ipairs(ids) do
    selected = adapter
    local count = #calls
    invoke("<leader>ta")
    wait_for(function() return #calls == count + 1 end)
    assert(calls[#calls].id == trees[adapter]:data().id)
    assert(calls[#calls].args.adapter == adapter and calls[#calls].args.suite == true)
    invoke("<leader>tl")
    wait_for(function() return #calls == count + 2 end)
    assert(vim.deep_equal(calls[#calls], calls[#calls - 1]))
  end

  local count = #calls
  run.run({ suite = true, adapter = ids[2], strategy = "dap", extra_args = { "--nocapture" } })
  wait_for(function() return #calls == count + 1 end)
  selected = ids[1] -- current UI/project context must not change the last run
  invoke("<leader>tl")
  wait_for(function() return #calls == count + 2 end)
  assert(vim.deep_equal(calls[#calls], calls[#calls - 1]), "rerun lost adapter, strategy or arguments")

  available = false
  count = #calls
  invoke("<leader>tl")
  wait_for(function() return notices[#notices] == "Last test run no longer exists" end)
  assert(#calls == count, "missing previous target fell back to a different suite")
end, debug.traceback)

package.loaded.neotest = original_neotest
vim.notify, vim.ui.select = original_notify, original_select
if not ok then error(err) end
print("tests/neotest-integration.lua: native suite/rerun consumer passed with Go/Rust/Vitest client fixtures; no tests or DAP launched")
