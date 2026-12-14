-- Real Rust adapter regression: no plugin/parser downloads and no live state.
-- Supply existing checkouts and a compiled Rust parser as read-only inputs.
local root = vim.fn.getcwd()
local plugins = assert(vim.env.NVIM_TEST_PLUGIN_ROOT, "set NVIM_TEST_PLUGIN_ROOT")
local parser = assert(vim.env.NVIM_TEST_RUST_PARSER, "set NVIM_TEST_RUST_PARSER to a compiled Rust parser")
for _, name in ipairs({ "neotest", "neotest-rust", "nvim-nio", "plenary.nvim" }) do
  vim.opt.rtp:prepend(vim.fs.joinpath(plugins, name))
end
vim.treesitter.language.add("rust", { path = parser })
local uv = vim.uv or vim.loop
local temp = assert(uv.fs_mkdtemp(vim.fs.joinpath(uv.os_tmpdir(), "azithro-rust-test-XXXXXX")))
temp = assert(uv.fs_realpath(temp))
local project = vim.fs.joinpath(temp, "project")
local old_target, old_cwd = vim.env.CARGO_TARGET_DIR, vim.fn.getcwd()
local function write(path, lines)
  vim.fn.mkdir(vim.fs.dirname(path), "p")
  vim.fn.writefile(lines, path)
end
write(vim.fs.joinpath(project, "Cargo.toml"), {
  "[package]", 'name = "azithro_discovery_fixture"', 'version = "0.1.0"', 'edition = "2024"',
})
local file = vim.fs.joinpath(project, "src", "main.rs")
write(file, {
  "fn main() {}", "#[cfg(test)]", "mod tests {", "    #[test]",
  "    fn add_returns_correct_answer() { assert_eq!(4, 2 + 2); }", "}",
})
local target = vim.fs.joinpath(project, "build-output")
vim.env.CARGO_TARGET_DIR = target
write(vim.fs.joinpath(target, "ignored.rs"), { "#[test] fn do_not_discover() {}" })

local ok, err = xpcall(function()
  -- Obtain the actual configured Rust adapter without loading unrelated ones.
  local neotest = require("neotest")
  local original_go, original_vitest = package.loaded["neotest-golang"], package.loaded["neotest-vitest"]
  local adapter
  package.loaded.neotest = { setup = function(opts) adapter = opts.adapters[2] end }
  package.loaded["neotest-golang"] = function() return {} end
  package.loaded["neotest-vitest"] = {}
  local spec = dofile(root .. "/lua/plugins/neotest.lua")
  spec.config()
  package.loaded.neotest = neotest
  package.loaded["neotest-golang"], package.loaded["neotest-vitest"] = original_go, original_vitest

  local nio, lib = require("nio"), require("neotest.lib")
  local done, success, failure, saw_fast_event = false, nil, nil, false
  nio.run(function()
    local files = lib.files.find(project, {
      filter_dir = function(...)
        saw_fast_event = saw_fast_event or vim.in_fast_event()
        return adapter.filter_dir(...)
      end,
    })
    assert(vim.tbl_contains(files, file), "source file was not found")
    assert(not vim.tbl_contains(files, vim.fs.joinpath(target, "ignored.rs")),
      "custom Cargo target directory was not excluded")
  end, function(passed, message)
    success, failure, done = passed, message, true
  end)
  assert(vim.wait(30000, function() return done end, 10), "directory scan timed out")
  assert(saw_fast_event, "regression fixture did not exercise a fast-event directory callback")
  assert(success, failure)

  -- Exercise actual discovery, Cargo execution and W4 rerun via the native client.
  vim.cmd.cd(vim.fn.fnameescape(project))
  vim.cmd.edit(vim.fn.fnameescape(file))
  local completed = 0
  neotest.setup({
    adapters = { adapter }, discovery = { concurrent = 1 },
    output_panel = { enabled = false }, -- No terminal UI in this headless check.
    consumers = {
      fixture_results = function(client)
        client.listeners.results = function(_, _, partial)
          if not partial then completed = completed + 1 end
        end
        return {}
      end,
    },
  })
  neotest.run.run(file)
  local adapter_id = "neotest-rust:" .. project
  assert(vim.wait(60000, function()
    local counts = neotest.state.status_counts(adapter_id)
    return completed > 0 and counts and counts.passed > 0
  end, 25), "real Rust discovery/test execution did not pass; see isolated neotest.log")
  local found = false
  for _, node in neotest.state.positions(adapter_id):iter_nodes() do
    local position = node:data()
    if position.type == "test" and position.name == "add_returns_correct_answer" then found = true end
    assert(position.name ~= "do_not_discover")
  end
  assert(found, "Rust test name was not discovered")
  local function invoke(lhs)
    for _, key in ipairs(spec.keys) do
      if key[1] == lhs then key[2](); return end
    end
    error("missing mapping: " .. lhs)
  end
  local function wait_for_run(previous_completed)
    assert(vim.wait(60000, function()
      local counts = neotest.state.status_counts(adapter_id)
      return completed > previous_completed and counts and counts.running == 0 and counts.passed > 0
    end, 25), "Rust suite/rerun did not finish")
  end
  local previous_completed = completed
  invoke("<leader>ta")
  wait_for_run(previous_completed)
  local last_position, args = neotest.run.get_last_run()
  assert(last_position == project and args.adapter == adapter_id and args.suite == true)
  previous_completed = completed
  invoke("<leader>tl")
  wait_for_run(previous_completed)
end, debug.traceback)

vim.cmd.cd(vim.fn.fnameescape(old_cwd))
vim.env.CARGO_TARGET_DIR = old_target
vim.fn.delete(temp, "rf")
if not ok then error(err) end
print("tests/rust-discovery.lua: fast-event scan, custom target exclusion, real Rust discovery/run and rerun passed")
