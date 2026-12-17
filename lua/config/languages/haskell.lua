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

-- Mason prepends its bin directory. Exclude it for both the wrapper and
-- the versioned server the wrapper selects for the project's GHC.
function M.wrapper()
  local mason = vim.env.MASON and vim.fs.joinpath(vim.env.MASON, "bin")
  local dirs = vim.tbl_filter(function(dir)
    return dir:sub(1, 1) == "/" and dir ~= mason
  end, vim.split(vim.env.PATH or "", ":"))
  for _, dir in ipairs(dirs) do
    local wrapper = vim.fs.joinpath(dir, "haskell-language-server-wrapper")
    if vim.fn.executable(wrapper) == 1 then
      return wrapper, table.concat(dirs, ":")
    end
  end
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
