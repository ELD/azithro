-- Keep nvim-lspconfig's root_dir: go.work, then go.mod, then .git.
-- It also handles files in the module cache and standard library.
return {
  server = "gopls",
  lsp = {
    filetypes = { "go", "gomod", "gowork", "gotmpl" },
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
        templateExtensions = { "gotmpl" },
        hints = {
          compositeLiteralFields = true,
          constantValues = true,
          functionTypeParameters = true,
          ignoredError = true,
        },
        staticcheck = true,
        usePlaceholders = true,
      },
    },
  },
  parsers = { "go", "gomod", "gosum", "gowork" },
  formatters = { "goimports", "gofumpt" },
  test = { plugin = "fredrikaverpil/neotest-golang", module = "neotest-golang" },
  debug = { plugin = "leoluz/nvim-dap-go", module = "dap-go", package = "delve" },
}
