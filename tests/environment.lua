package.path = "./lua/?.lua;./lua/?/init.lua;" .. package.path

local uv = vim.uv or vim.loop
local temp = assert(uv.fs_mkdtemp(vim.fs.joinpath(uv.os_tmpdir(), "azithro-env-test-XXXXXX")))
local original_path = vim.env.PATH
local original_rust = vim.g.rustaceanvim
local function write(path, contents, executable)
  vim.fn.mkdir(vim.fs.dirname(path), "p")
  vim.fn.writefile(vim.split(contents, "\n", { plain = true }), path)
  if executable then assert(uv.fs_chmod(path, 493)) end
end

local ok, err = xpcall(function()
  local mason = vim.fs.joinpath(temp, "mason")
  local project_bin = vim.fs.joinpath(temp, "project", "bin")
  for _, name in ipairs({ "prettier", "prettierd", "gopls", "rust-analyzer", "go", "node" }) do
    write(vim.fs.joinpath(project_bin, name), "#!/bin/sh\necho project-" .. name, true)
    if name ~= "go" and name ~= "node" then
      write(vim.fs.joinpath(mason, "bin", name), "#!/bin/sh\necho mason-" .. name, true)
    end
  end
  vim.env.PATH = project_bin .. ":" .. original_path
  package.loaded["config.runtime"] = { tool_provider = "mason" }
  package.loaded["mason.settings"] = { current = { install_root_dir = mason } }
  local tools = require("config.tools")
  local conform = dofile("lua/plugins/conform.lua")
  for _, name in ipairs({ "prettier", "prettierd" }) do
    local command = conform.opts.formatters[name].command()
    assert(command == vim.fs.joinpath(mason, "bin", name))
    assert(vim.system({ command }, { text = true }):wait().stdout == "mason-" .. name .. "\n")
  end
  assert(conform.opts.formatters.rustfmt == nil, "rustfmt belongs to the project toolchain")
  local lint = { linters = { hadolint = {}, ["markdownlint-cli2"] = {}, shellcheck = {} } }
  package.loaded.lint = lint
  dofile("lua/plugins/lint.lua").config()
  for name, linter in pairs(lint.linters) do
    assert(linter.cmd() == vim.fs.joinpath(mason, "bin", name))
  end
  for _, name in ipairs({ "go", "node" }) do
    assert(vim.fn.exepath(name) == vim.fs.joinpath(project_bin, name))
  end
  local missing = tools.command("stylua")
  assert(missing == vim.fs.joinpath(mason, "bin", "stylua") and vim.fn.executable(missing) == 0,
    "missing Mason formatter must not silently become a project formatter")

  local tsserver = tools.mason_path("packages", "typescript-language-server", "node_modules", "typescript", "lib", "tsserver.js")
  write(tsserver, "// fixture server, not executed")
  local configured
  package.loaded["typescript-tools"] = { setup = function(opts) configured = opts end }
  local typescript = dofile("lua/plugins/typescript.lua")
  typescript.config(typescript, typescript.opts)
  assert(configured.settings.tsserver_path == tsserver)
  assert(typescript.opts.settings.tsserver_path == nil, "must not mutate shared options")
  vim.fn.delete(tsserver)
  local setup_ok, setup_err = pcall(typescript.config, typescript, typescript.opts)
  assert(not setup_ok and tostring(setup_err):find("Mason TypeScript server is missing", 1, true))

  local rust = dofile("lua/plugins/rust.lua")
  rust.init()
  assert(vim.g.rustaceanvim.server.cmd == nil, "preserve Rustaceanvim's PATH-based discovery")
  local lsp = dofile("lua/plugins/lsp/mason-lspconfig.lua")
  assert(lsp.dependencies[2].opts.PATH == "prepend")

  -- A working PATH fallback for Delve cannot satisfy an explicit formatter path.
  for _, name in ipairs({ "dlv", "stylua" }) do
    write(vim.fs.joinpath(project_bin, name), "#!/bin/sh\nexit 1", true)
  end
  local health = require("config.health")
  local function report() return table.concat(health.report(), "\n") end
  local text = report()
  assert(text:find(missing .. "  [missing]", 1, true) and text:find(":MasonToolsInstall", 1, true))
  assert(text:find("Go (Delve): " .. project_bin .. "/dlv", 1, true))
  assert(text:find("Mason package delve: [missing]", 1, true))
  assert(text:find(tsserver .. "  [missing]", 1, true))
  assert(not package.loaded.dap and not package.loaded.conform and not package.loaded["mason-registry"])

  -- Nix mode must not resolve paths through Mason, even if Mason was used earlier.
  package.loaded["config.runtime"] = { tool_provider = "nix" }
  package.loaded["mason.settings"] = nil
  package.preload["mason.settings"] = function() error("Nix mode loaded Mason") end
  vim.env.AZITHRO_JS_DEBUG_COMMAND = project_bin .. "/node"
  vim.env.AZITHRO_JS_DEBUG_SERVER = "/unused-script.js"
  local external = report()
  assert(external:find("stylua: " .. project_bin .. "/stylua", 1, true))
  assert(external:find("AZITHRO_JS_DEBUG_COMMAND: " .. project_bin .. "/node", 1, true))
  assert(not external:find("unused-script", 1, true) and not external:find(":Mason", 1, true))
  for _, name in ipairs({ "prettier", "prettierd", "gopls", "rust-analyzer" }) do
    assert(tools.command(name) == name)
    assert(vim.system({ tools.command(name) }, { text = true }):wait().stdout == "project-" .. name .. "\n")
  end
  typescript.config(typescript, typescript.opts)
  assert(configured.settings.tsserver_path == nil)
  for name, linter in pairs(lint.linters) do assert(linter.cmd() == name) end
end, debug.traceback)

vim.env.PATH = original_path
vim.g.rustaceanvim = original_rust
vim.fn.delete(temp, "rf")
if not ok then error(err) end
print("tests/environment.lua: provider resolution and project-runtime separation passed (fixture tools)")
