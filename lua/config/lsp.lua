vim.lsp.config("eslint", {
  settings = { format = false },
})

vim.lsp.config("gopls", {
  settings = {
    gopls = {
      analyses = {
        fieldalignment = true,
        nilness = true,
        shadow = true,
        unusedparams = true,
        unusedwrite = true,
        useany = true,
      },
      gofumpt = true,
      staticcheck = true,
      usePlaceholders = true,
    },
  },
})

vim.lsp.config("jsonls", {
  settings = { json = { validate = { enable = true } } },
})

vim.lsp.config("lua_ls", {
  settings = {
    Lua = {
      runtime = { version = "LuaJIT" },
      diagnostics = { globals = { "vim" } },
      workspace = {
        library = {
          vim.fs.joinpath(vim.env.VIMRUNTIME, "lua"),
          vim.fs.joinpath(vim.fn.stdpath("config"), "lua"),
        },
        checkThirdParty = false,
      },
    },
  },
})

vim.lsp.config("yamlls", {
  settings = { yaml = { keyOrdering = false, validate = true } },
})
