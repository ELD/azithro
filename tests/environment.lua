local mason = vim.fn.tempname()
package.loaded["mason.settings"] = { current = { install_root_dir = mason } }
local conform = require("plugins.conform").opts
local lint = { linters = { hadolint = {}, ["markdownlint-cli2"] = {}, shellcheck = {} } }
package.loaded.lint = lint
require("plugins.lint").config()

-- Missing Mason tools must not silently fall back to executables on PATH.
assert(conform.formatters.prettier.command() == mason .. "/bin/prettier")
assert(lint.linters.shellcheck.cmd() == mason .. "/bin/shellcheck")
assert(conform.formatters.rustfmt == nil, "rustfmt belongs to the project toolchain")
local report = table.concat(require("config.health").report(), "\n")
assert(report:find(mason .. "/bin/prettier  [missing]", 1, true))
assert(not package.loaded.dap and not package.loaded.neotest and not package.loaded["mason-registry"])

-- Changing tabs must not relabel a running session or previously discovered suites.
local project = vim.fn.tempname()
vim.fn.mkdir(project, "p")
local original = vim.fn.getcwd()
package.loaded.neotest = { state = { adapter_ids = function() return { "go:" .. original } end } }
package.loaded.dap = { session = function() return { config = { cwd = original .. "/service" } } end }
vim.cmd.tabnew()
vim.cmd.tcd(vim.fn.fnameescape(project))
report = table.concat(require("config.health").report(), "\n")
assert(report:find("go:" .. original, 1, true))
assert(report:find("Launch workspace: " .. vim.fn.getcwd(), 1, true))
assert(report:find("Current session cwd: " .. original .. "/service", 1, true))
vim.cmd.tabclose()
package.loaded.neotest, package.loaded.dap = nil, nil

local ts = require("plugins.typescript")
local settings
local client = {}
function client:request(method)
  assert(self == client)
  return method
end
package.loaded["typescript-tools.utils"] = { get_typescript_client = function() return client end }
package.loaded["typescript-tools"] = { setup = function(opts) settings = opts.settings end }
assert(not pcall(ts.config, ts, ts.opts), "missing Mason tsserver was accepted")
local script = mason .. "/packages/typescript-language-server/node_modules/typescript/lib/tsserver.js"
vim.fn.mkdir(vim.fs.dirname(script), "p")
vim.fn.writefile({}, script)
ts.config(ts, ts.opts)
assert(settings.tsserver_path == script and not ts.opts.settings.tsserver_path)
local view = require("typescript-tools.utils").get_typescript_client(0)
assert(view.request("imports") == "imports" and view:request("diagnostics") == "diagnostics")

local mason_spec = require("plugins.lsp.mason-lspconfig")
local mason_lsp = mason_spec.opts
for _, name in ipairs({ "ts_ls", "rust_analyzer" }) do
  assert(vim.tbl_contains(mason_lsp.ensure_installed, name), "missing plugin-owned server: " .. name)
end
assert(not vim.tbl_contains(mason_lsp.ensure_installed, "hls"))
assert(not vim.tbl_contains(mason_lsp.automatic_enable, "hls"))
assert(not vim.tbl_contains(mason_lsp.ensure_installed, "zls"))
assert(not vim.tbl_contains(mason_lsp.automatic_enable, "zls"))

local haskell = require("config.languages.haskell")
local src = project .. "/pkg/src/Main.lhs"
vim.fn.mkdir(vim.fs.dirname(src), "p")
vim.fn.mkdir(project .. "/.cabal")
assert(haskell.root(src) == nil)
vim.fn.writefile({}, project .. "/pkg/demo.cabal")
assert(haskell.root(src) == project .. "/pkg")
for _, marker in ipairs({ "hie.yaml", "cabal.project", "stack.yaml" }) do
  vim.fn.writefile({}, project .. "/" .. marker)
  assert(haskell.root(src) == project, marker)
  vim.fn.delete(project .. "/" .. marker)
end

-- An existing Mason HLS must not shadow the project toolchain.
local wrapper = "/haskell-language-server-wrapper"
vim.fn.mkdir(mason .. "/bin", "p")
assert(vim.uv.fs_symlink(vim.v.progpath, mason .. "/bin" .. wrapper))
vim.env.MASON, vim.env.PATH = mason, mason .. "/bin"
assert(not haskell.wrapper())
assert(vim.uv.fs_symlink(vim.v.progpath, project .. wrapper))
vim.env.PATH = vim.env.PATH .. ":" .. project
assert(vim.uv.fs_symlink(vim.v.progpath, mason .. "/bin/zls"))
assert(vim.uv.fs_symlink(vim.v.progpath, project .. "/zls"))
local enabled, hls_count, zls_count = nil, 0, 0
vim.lsp.enable = function(servers)
  if servers == "zls" then zls_count = zls_count + 1; return end
  if servers == "hls" then hls_count = hls_count + 1 else enabled = servers end
end
package.loaded["mason-lspconfig"] = { setup = function() end }
mason_spec.config(mason_spec, mason_lsp)
assert(hls_count == 1 and not enabled)
assert(zls_count == 1 and vim.lsp.config.zls.cmd[1] == project .. "/zls")
assert(vim.lsp.config.zls.cmd_env.PATH == project)
assert(vim.tbl_contains(mason_lsp.automatic_enable, "tailwindcss"))
local web = project .. "/web"
vim.fn.mkdir(web .. "/src", "p")
vim.fn.mkdir(web .. "/.git")
local buf = vim.fn.bufadd(web .. "/src/app.tsx")
local function tailwind_root()
  local root
  vim.lsp.config.tailwindcss.root_dir(buf, function(dir) root = dir end)
  return root
end
vim.fn.writefile({ '{"scripts":{"build":"tailwindcss"}}' }, web .. "/package.json")
assert(not tailwind_root())
vim.fn.writefile({ '{"devDependencies":{"tailwindcss":"^4"}}' }, web .. "/package.json")
assert(tailwind_root() == web)
vim.fn.writefile({}, web .. "/src/tailwind.config.ts")
assert(tailwind_root() == web .. "/src")
local hls = vim.lsp.config.hls
assert(vim.deep_equal(hls.cmd, { project .. wrapper, "--lsp" }) and hls.cmd_env.PATH == project)
assert(vim.deep_equal(hls.filetypes, { "haskell", "lhaskell", "cabal" }))
assert(hls.settings.haskell.formattingProvider == "fourmolu" and hls.settings.haskell.plugin.hlint.globalOn)
local parsers
package.loaded["tree-sitter-manager"] = { setup = function(opts) parsers = opts.ensure_installed end }
require("plugins.treesitter-manager").config()
assert(vim.tbl_contains(parsers, "haskell") and vim.tbl_contains(parsers, "go"))

-- Reuse the same callbacks to exercise late resolution in both providers.
vim.env.AZITHRO_TOOL_PROVIDER = "nix"
vim.env.MASON, vim.env.PATH = nil, project
package.loaded["config.lsp"] = nil
package.loaded["config.runtime"] = nil
package.loaded["plugins.lsp.mason-lspconfig"] = nil
package.loaded["mason.settings"] = nil
package.preload["mason.settings"] = function() error("Nix mode loaded Mason") end
assert(conform.formatters.prettier.command() == "prettier")
assert(lint.linters.shellcheck.cmd() == "shellcheck")
ts.config(ts, ts.opts)
assert(settings.tsserver_path == nil, "Nix inherited Mason's tsserver")

require("plugins.lsp.mason-lspconfig").config()
assert(hls_count == 2)
assert(zls_count == 2)
assert(vim.deep_equal(mason_lsp.automatic_enable, enabled), "Mason and Nix enable different servers")
assert(vim.tbl_contains(enabled, "gopls"))
assert(not vim.tbl_contains(enabled, "ts_ls") and not vim.tbl_contains(enabled, "rust_analyzer"))
