local spec = require("plugins.neotest")
local ids, calls, picker, reran, watched, stopped = {}, {}
local adapters, scheduled = {}, false
local neotest = {
  run = {
    run = function(args) table.insert(calls, args) end,
    run_last = function(...) reran = select("#", ...) end,
  },
  watch = {
    toggle = function(path) watched = path end,
    stop = function(...) stopped = select("#", ...) end,
  },
}
package.loaded.neotest = neotest
package.loaded["neotest.config"] = { adapters = adapters }
package.loaded.nio = {
  create = function(fn) return fn end,
  scheduler = function() scheduled = true end,
}
neotest.setup = function(opts)
  neotest.suites = opts.consumers.suites({ get_adapters = function() return ids end })
end
local function is_go_test(file) return file:match("_test%.go$") ~= nil end
local function is_vitest_test(file) return file:match("%.test%.ts$") ~= nil end
local go_setups = 0
package.loaded["neotest-golang"] = function()
  go_setups = go_setups + 1
  return { name = "go", is_test_file = is_go_test }
end
package.preload["neotest-vitest"] = function() return { name = "vitest", is_test_file = is_vitest_test } end
local base = vim.fn.tempname()
local rust = {
  name = "rust",
  root = function(dir)
    assert(scheduled and dir == base .. "/tools/crate")
    return base .. "/tools"
  end,
  filter_dir = function(_, path)
    assert(scheduled, "Rust filter ran before scheduling")
    return path ~= "custom-target"
  end,
}
package.preload["neotest-rust"] = function() return rust end
vim.ui.select = function(choices, _, callback)
  assert(vim.deep_equal(choices, { "go:/mono/a", "go:/mono/b" }))
  picker = callback
end
vim.notify = function() end
local function invoke(key)
  for _, mapping in ipairs(spec.keys) do
    if mapping[1] == "<leader>" .. key then return mapping[2]() end
  end
  error("missing mapping: " .. key)
end

local function fixture(path)
  local file = base .. "/" .. path
  vim.fn.mkdir(vim.fs.dirname(file), "p")
  assert(vim.fn.writefile({}, file) == 0)
  return file
end
fixture("go.work")
fixture("a/go.mod")
fixture("a/sub/go.mod")
fixture("tools/crate/Cargo.toml")
fixture("web/package.json")
for _, tool in ipairs({ "go", "cargo" }) do
  assert(vim.uv.fs_symlink(vim.v.progpath, base .. "/" .. tool))
end
vim.env.PATH = base
vim.cmd.cd(base)
local first = fixture("a/a_test.go")
local nested = fixture("a/sub/sub_test.go")
vim.cmd.edit(fixture("orphan_test.go"))
spec.config()
assert(go_setups == 0 and #adapters == 0)
vim.cmd.edit("a/a_test.go")
assert(#adapters == 1 and adapters[1].root(base) == base .. "/a")
assert(not adapters[1].filter_dir("sub", "sub", base .. "/a"))
assert(adapters[1].is_test_file(first) and not adapters[1].is_test_file(nested))
vim.cmd.edit(nested)
assert(go_setups == 1 and not package.loaded["neotest-rust"] and not package.loaded["neotest-vitest"])
assert(#adapters == 2 and adapters[2].root(base) == base .. "/a/sub")
assert(adapters[2].is_test_file(nested) and not adapters[2].is_test_file(first))
vim.cmd.edit(fixture("tools/crate/src/lib.rs"))
assert(not package.loaded["neotest-vitest"])
assert(adapters[3] ~= rust and adapters[3].root(base) == base .. "/tools")
scheduled = false
assert(adapters[3].filter_dir("src", "src") and not adapters[3].filter_dir("build", "custom-target"))
local web_test = fixture("web/demo.test.ts")
vim.cmd.edit(web_test)
assert(adapters[4].root(base) == base .. "/web")
assert(adapters[4].is_test_file(web_test))
assert(not adapters[4].is_test_file(base .. "/web/demo.ts"), "Vitest adapter claimed a non-test file")
assert(not adapters[4].is_test_file(base .. "/a/other.test.ts"), "Vitest adapter claimed another project")
vim.cmd.edit(fixture("orphan_test.go"))
vim.cmd.edit(first)
assert(#adapters == 4, "orphan or returning buffer registered an extra suite")

invoke("ta")
assert(#calls == 0 and not picker)
ids = { "go:/mono/b" }
invoke("ta")
assert(not picker and vim.deep_equal(calls[1], { suite = true, adapter = ids[1] }))
ids[2] = "go:/mono/a"
invoke("ta")
picker(nil)
assert(#calls == 1, "cancelled picker ran a suite")
invoke("ta")
picker("go:/mono/a")
assert(calls[2].adapter == "go:/mono/a" and ids[1] == "go:/mono/b")
invoke("tl")
assert(reran == 0, "rerun must retain Neotest's previous target, arguments and strategy")
invoke("tf")
invoke("tw")
assert(calls[3] == first and watched == first)
vim.cmd.bwipeout()
invoke("tW")
assert(stopped == 0, "stop-all must not depend on the current buffer")
