local root = vim.fn.tempname() .. "/project with spaces"
local package_dir = root .. "/library"
local bin = root .. "/bin"
vim.fn.mkdir(bin, "p")
vim.fn.mkdir(package_dir .. "/src", "p")
vim.fn.writefile({}, root .. "/cabal.project")
vim.fn.writefile({}, package_dir .. "/demo.cabal")
vim.env.PATH = bin
for _, tool in ipairs({ "cabal", "ghci", "haskell-language-server-wrapper" }) do
  assert(vim.uv.fs_symlink(vim.v.progpath, bin .. "/" .. tool))
end

local opened, warning
vim.notify = function(message) warning = message end
Snacks = { terminal = {
  get = function() return nil end,
  open = function(cmd, opts) opened = { cmd, opts.cwd } end,
} }
local run = require("config.haskell_terminal").run
local function check(action, cmd, cwd)
  opened = nil
  run(action)
  assert(vim.deep_equal(opened, { cmd, cwd }), vim.inspect(opened))
end
vim.api.nvim_buf_set_name(0, package_dir .. "/src/Example.hs")
check("build", { "cabal", "build", "all" }, root)
check("test", { "cabal", "test", "all" }, root)
check("repl", { "cabal", "repl" }, package_dir)
check("versions", { bin .. "/haskell-language-server-wrapper", "--probe-tools" }, root)

local standalone = vim.fn.tempname() .. ".lhs"
vim.api.nvim_buf_set_name(0, standalone)
check("repl", { "ghci", standalone }, vim.fs.dirname(standalone))
opened = nil
run("reload")
assert(not opened and warning:find("SPC Hi"))
run("test")
assert(not opened and warning:find("No cabal.project", 1, true))
