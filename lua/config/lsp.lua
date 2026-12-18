local go = require("config.languages.go")
local haskell = require("config.languages.haskell")

vim.lsp.config("eslint", {
  settings = { format = false },
})

-- lspconfig's .git fallback also starts Tailwind in unrelated repositories.
vim.lsp.config("tailwindcss", {
  root_dir = function(buf, on_dir)
    for dir in vim.fs.parents(vim.api.nvim_buf_get_name(buf)) do
      for _, ext in ipairs({ "js", "ts", "cjs", "mjs", "cts", "mts" }) do
        if vim.uv.fs_stat(dir .. "/tailwind.config." .. ext) then return on_dir(dir) end
      end
      local manifest = dir .. "/package.json"
      if vim.fn.filereadable(manifest) == 1 then
        local ok, pkg = pcall(function()
          return vim.json.decode(table.concat(vim.fn.readfile(manifest), "\n"))
        end)
        if ok and type(pkg) == "table" then
          for _, field in ipairs({ "dependencies", "devDependencies", "peerDependencies" }) do
            if type(pkg[field]) == "table" and pkg[field].tailwindcss then return on_dir(dir) end
          end
        end
      end
      if vim.uv.fs_stat(dir .. "/.git") then break end
    end
  end,
})

vim.lsp.config(go.server, go.lsp)

-- Use the ZLS installed alongside Zig, even if Mason still has an older copy.
local zls, zig_path = require("config.toolchain").find("zls")
if zls then
  vim.lsp.config("zls", { cmd = { zls }, cmd_env = { PATH = zig_path } })
  vim.lsp.enable("zls")
end

-- HLS comes from the GHC toolchain, not Mason, in both provider modes.
local wrapper, path = haskell.wrapper()
if wrapper then
  vim.lsp.config(haskell.server, vim.tbl_extend("force", haskell.lsp, {
    cmd = { wrapper, "--lsp" },
    cmd_env = { PATH = path },
  }))
  vim.lsp.enable(haskell.server)
end

vim.lsp.config("jsonls", {
  settings = { json = { validate = { enable = true } } },
})

if vim.fn.executable("nil") == 1 then
  vim.lsp.enable("nil_ls")
end

vim.lsp.config("yamlls", {
  settings = { yaml = { keyOrdering = false, validate = true } },
})
