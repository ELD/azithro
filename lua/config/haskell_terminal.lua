local haskell = require("config.languages.haskell")
local M = {}

local function warn(message)
  vim.notify(message, vim.log.levels.WARN)
end

function M.run(action)
  local file = vim.api.nvim_buf_get_name(0)
  local root = haskell.root(file) or vim.fs.dirname(file)
  local opts = { cwd = root, count = 1, win = { position = "bottom", height = 0.35 } }
  local cmd
  if action == "versions" then
    local wrapper, path = haskell.wrapper()
    if not wrapper then return warn("HLS wrapper missing. Supply it with GHC through Nix and restart Neovim.") end
    opts.env = { PATH = path }
    cmd = { wrapper, "--probe-tools" }
  else
    local package_dir = haskell.package_dir(file)
    local project = vim.fs.root(file, "cabal.project")
    if action == "build" or action == "test" then
      opts.cwd = project or package_dir
      if not opts.cwd then return warn("No cabal.project or .cabal file above this buffer") end
      cmd = { "cabal", action, "all" }
    else
      -- Start in the package so Cabal can choose a component in a multi-package project.
      opts.cwd = package_dir or project or root
      cmd = (package_dir or project) and { "cabal", "repl" } or { "ghci", file }
    end
  end

  if vim.fn.executable(cmd[1]) == 0 then
    return warn("Missing " .. cmd[1] .. ". Supply matching GHC and HLS through Nix and restart Neovim.")
  end
  if action == "reload" or action == "quit" or action == "repl" then
    opts.create = false
    local term = Snacks.terminal.get(cmd, opts)
    local job = term and term:buf_valid() and vim.b[term.buf].terminal_job_id
    if job and vim.fn.jobwait({ job }, 0)[1] == -1 then
      if action == "repl" then return term:show():focus() end
      return vim.api.nvim_chan_send(job, ":" .. action .. "\n")
    end
    if action ~= "repl" then return warn("Start GHCi for this package with SPC Hi first") end
    if term then term:close() end
  else
    opts.interactive = false
  end
  Snacks.terminal.open(cmd, opts)
end

return M
