local debug = require("config.debug")
local dap = { adapters = {} }
local error_message
vim.notify = function(message, level)
  assert(level == vim.log.levels.ERROR)
  error_message = message
end

local function resolve_adapter(name)
  local result
  error_message = nil
  dap.adapters[name](function(adapter) result = adapter end)
  return result
end

local function resolve(name)
  local adapter = resolve_adapter(name)
  return adapter and adapter.executable
end

-- Stand in for Node without depending on a local toolchain or launching anything.
local root = vim.fn.tempname()
vim.fn.mkdir(root, "p")
assert(vim.uv.fs_symlink(vim.v.progpath, root .. "/node"))
vim.env.PATH = root
local node = vim.fn.exepath("node")
assert(node ~= "")
debug.setup_adapters(dap, "nix")
assert(not resolve("pwa-node") and error_message:find("AZITHRO_JS_DEBUG_COMMAND"))
vim.env.AZITHRO_JS_DEBUG_SERVER = root .. "/server.js"
vim.fn.writefile({}, vim.env.AZITHRO_JS_DEBUG_SERVER)
local js_adapter = resolve_adapter("pwa-node")
local js = js_adapter.executable
assert(js.command == node and vim.deep_equal(js.args, { vim.env.AZITHRO_JS_DEBUG_SERVER, "${port}" }))
vim.env.AZITHRO_JS_DEBUG_COMMAND = "relative"
assert(not resolve("pwa-node") and error_message:find("absolute path"))
vim.env.AZITHRO_JS_DEBUG_COMMAND = vim.v.progpath
assert(resolve("pwa-node").command == vim.v.progpath, "wrapper must override script")

vim.env.AZITHRO_CODELLDB_COMMAND = vim.v.progpath
vim.env.AZITHRO_LIBLLDB_PATH = root .. "/liblldb"
assert(not resolve("codelldb") and error_message:find("library not found"))
vim.fn.writefile({}, vim.env.AZITHRO_LIBLLDB_PATH)
assert(vim.deep_equal(resolve("codelldb").args, { "--liblldb", vim.env.AZITHRO_LIBLLDB_PATH, "--port", "${port}" }))
assert(resolve_adapter("codelldb").host == "127.0.0.1",
  "CodeLLDB must use IPv4 loopback because nvim-dap tries only the first localhost address")

local script = root .. "/js-debug/src/dapDebugServer.js"
local pkg = { is_installed = function() return false end, get_install_path = function() return root end }
package.loaded["mason-registry"] = { get_package = function() return pkg end }
debug.setup_adapters(dap, "mason")
assert(not resolve("pwa-node") and error_message:find("not installed"))
pkg.is_installed = function() return true end
vim.fn.mkdir(vim.fs.dirname(script), "p")
vim.fn.writefile({}, script)
assert(resolve("pwa-node").args[1] == script, "Mason picked up the Nix override")

local original_runtime = package.loaded["config.runtime"]
local original_dap = package.loaded.dap
local original_dap_utils = package.loaded["dap.utils"]
local original_dapui = package.loaded.dapui
local original_virtual_text = package.loaded["nvim-dap-virtual-text"]
local original_dap_go = package.loaded["dap-go"]
local original_command_lookup = vim.api.nvim_get_commands
package.loaded["config.runtime"] = { tool_provider = "nix" }
local project_launch = {
  name = "Rust project launch",
  type = "codelldb",
  request = "launch",
  program = "${workspaceFolder}/target/debug/project",
}
local configured_dap = {
  adapters = {},
  configurations = { rust = { project_launch } },
  listeners = { before = { attach = {}, launch = {}, event_terminated = {}, event_exited = {} } },
}
package.loaded.dap = configured_dap
package.loaded["dap.utils"] = { pick_process = function() end }
package.loaded.dapui = { setup = function() end, open = function() end, close = function() end }
package.loaded["nvim-dap-virtual-text"] = { setup = function() end }
package.loaded["dap-go"] = { setup = function() end }
vim.api.nvim_get_commands = function() return { DapNew = true } end
dofile("lua/plugins/dap.lua").config()
vim.api.nvim_get_commands = original_command_lookup

local rust_configurations = configured_dap.configurations.rust
assert(rust_configurations[1] == project_launch, "Rust setup replaced a project launch configuration")
assert(#rust_configurations == 2, "Rust setup should add only the manual fallback")
assert(rust_configurations[2].name == "Launch executable"
  and rust_configurations[2].type == "codelldb"
  and rust_configurations[2].request == "launch"
  and rust_configurations[2].cwd == "${workspaceFolder}"
  and type(rust_configurations[2].program) == "function",
  "Rust manual executable fallback is incomplete")
dofile("lua/plugins/dap.lua").config()
assert(#configured_dap.configurations.rust == 2, "Rust setup duplicated its manual fallback")

for _, language in ipairs({ "javascript", "javascriptreact", "typescript", "typescriptreact" }) do
  local configurations = configured_dap.configurations[language]
  assert(configurations[1].type == "pwa-node" and configurations[1].sourceMaps,
    language .. " launch config must enable Node source maps")
  assert(configurations[2].type == "pwa-node" and configurations[2].sourceMaps,
    language .. " attach config must enable Node source maps")
end

package.loaded["config.runtime"] = original_runtime
package.loaded.dap = original_dap
package.loaded["dap.utils"] = original_dap_utils
package.loaded.dapui = original_dapui
package.loaded["nvim-dap-virtual-text"] = original_virtual_text
package.loaded["dap-go"] = original_dap_go
