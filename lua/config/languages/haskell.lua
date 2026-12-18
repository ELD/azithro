local M = {
  server = "hls",
  parsers = { "haskell" },
}

function M.package_dir(path)
  return vim.fs.root(path, function(name, dir)
    return name:match("^.+%.cabal$") ~= nil and vim.fn.filereadable(vim.fs.joinpath(dir, name)) == 1
  end)
end

-- Prefer a project-wide cradle or build plan over a nested package.
function M.root(path)
  if path == "" then return nil end
  return vim.fs.root(path, { "hie.yaml", "stack.yaml", "cabal.project" }) or M.package_dir(path)
end

function M.wrapper()
  return require("config.toolchain").find("haskell-language-server-wrapper")
end

M.lsp = {
  filetypes = { "haskell", "lhaskell", "cabal" },
  root_dir = function(bufnr, on_dir)
    local file = vim.api.nvim_buf_get_name(bufnr)
    on_dir(M.root(file) or vim.fs.dirname(file))
  end,
  settings = {
    haskell = {
      formattingProvider = "fourmolu",
      plugin = { hlint = { globalOn = true } },
    },
  },
}

return M
