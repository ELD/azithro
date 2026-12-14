local spec = dofile("lua/plugins/neotest.lua")
local original_neotest = package.loaded.neotest
local original_select, original_notify = vim.ui.select, vim.notify
local ids, calls, choices, notices = {}, {}, {}, {}
local last_args

local function mapping(lhs)
  for _, key in ipairs(spec.keys) do
    if key[1] == lhs then return key end
  end
  error("missing mapping: " .. lhs)
end

local ok, err = xpcall(function()
  -- The new keys must not duplicate or replace existing plugin mappings.
  local keys = {}
  for _, key in ipairs(spec.keys) do
    assert(not keys[key[1]], "duplicate test mapping: " .. key[1])
    keys[key[1]] = true
  end
  for _, lhs in ipairs({ "tt", "tf", "td", "ts", "to", "tO", "tw", "tS", "ta", "tl" }) do
    assert(keys["<leader>" .. lhs], "existing mapping lost: " .. lhs)
  end
  package.loaded.neotest = {
    state = { adapter_ids = function() return ids end },
    run = {
      run = function(args) calls[#calls + 1] = args end,
      run_last = function(...) last_args = { n = select("#", ...), ... } end,
    },
  }
  vim.notify = function(message, level) notices[#notices + 1] = { message, level } end
  vim.ui.select = function(items, opts, callback)
    choices[#choices + 1] = { items = items, opts = opts, callback = callback }
  end
  local suite, last = mapping("<leader>ta")[2], mapping("<leader>tl")[2]
  suite()
  assert(#calls == 0 and #choices == 0 and #notices == 1)
  assert(notices[1][1]:find("No test suites discovered", 1, true))

  -- Each configured adapter receives explicit suite scope, independent of cwd.
  for _, adapter in ipairs({ "neotest-golang:/workspace/go", "neotest-rust:/workspace/rust", "neotest-vitest:/workspace/web" }) do
    ids = { adapter }
    suite()
    assert(vim.deep_equal(calls[#calls], { suite = true, adapter = adapter }))
    assert(#choices == 0)
  end

  -- Different roots for the same adapter, as well as different frameworks,
  -- require a choice; sorting must not mutate Neotest's own adapter list.
  ids = { "neotest-vitest:/mono/web", "neotest-golang:/mono/service-b", "neotest-golang:/mono/service-a" }
  local before = vim.deepcopy(ids)
  local count = #calls
  suite()
  assert(#calls == count and #choices == 1)
  assert(vim.deep_equal(ids, before))
  local choice = choices[1]
  assert(choice.items[1] == "neotest-golang:/mono/service-a")
  assert(choice.opts.prompt:find("project root", 1, true))
  choice.callback(nil)
  assert(#calls == count, "cancelled picker ran tests")
  choice.callback(choice.items[2])
  assert(vim.deep_equal(calls[#calls], { suite = true, adapter = choice.items[2] }))

  last()
  assert(last_args.n == 0, "rerun-last must not override adapter, position or strategy")

  -- The Rust filter must schedule before its synchronous metadata lookup,
  -- preserving the upstream filtering behavior without mutating the adapter.
  local scheduled, configured = false, nil
  local rust = {
    name = "neotest-rust",
    filter_dir = function(name, relative, root)
      assert(scheduled, "Rust metadata filter was called before scheduling")
      assert(root == "/workspace/rust")
      return relative ~= "custom-target"
    end,
  }
  local old_rust, old_go, old_vitest, old_nio = package.loaded["neotest-rust"],
    package.loaded["neotest-golang"], package.loaded["neotest-vitest"], package.loaded.nio
  package.loaded["neotest-rust"] = rust
  package.loaded["neotest-golang"] = function() return {} end
  package.loaded["neotest-vitest"] = {}
  package.loaded.nio = { scheduler = function() scheduled = true end }
  package.loaded.neotest = { setup = function(opts) configured = opts end }
  spec.config()
  local wrapped = configured.adapters[2]
  assert(wrapped ~= rust and wrapped.name == rust.name and wrapped.filter_dir ~= rust.filter_dir)
  assert(wrapped.filter_dir("src", "src", "/workspace/rust"))
  scheduled = false
  assert(not wrapped.filter_dir("custom-target", "custom-target", "/workspace/rust"))
  package.loaded["neotest-rust"], package.loaded["neotest-golang"],
    package.loaded["neotest-vitest"], package.loaded.nio = old_rust, old_go, old_vitest, old_nio
end, debug.traceback)

package.loaded.neotest = original_neotest
vim.ui.select, vim.notify = original_select, original_notify
if not ok then error(err) end
print("tests/neotest.lua: suite scope, adapter selection, cancellation and rerun-last mappings passed")
