local go = require("config.languages.go")
local M = {}

M.formatters = vim.list_extend(vim.list_slice(go.formatters), { "prettierd", "prettier", "stylua", "shfmt", "taplo" })
M.linters = { "hadolint", "markdownlint-cli2", "shellcheck" }
M.adapters = { go.debug.package, "codelldb", "js-debug-adapter" }

function M.mason_path(...)
  return vim.fs.joinpath(require("mason.settings").current.install_root_dir, ...)
end

function M.tsserver_path(root)
  return vim.fs.joinpath(root or M.mason_path(), "packages", "typescript-language-server",
    "node_modules", "typescript", "lib", "tsserver.js")
end

-- Resolve at execution time, after Mason setup. Nix mode never loads Mason.
-- Use an absolute Mason path rather than a project-local formatter override.
function M.command(name, root)
  if require("config.runtime").tool_provider == "mason" then
    return vim.fs.joinpath(root or M.mason_path(), "bin", name)
  end
  return name
end

return M
