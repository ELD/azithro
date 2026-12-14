return {
  "saghen/blink.cmp",
  version = vim.version.range("1.*"),
  dependencies = {
    "rafamadriz/friendly-snippets",
    { "saghen/blink.compat", version = vim.version.range("2.*") },
  },

  ---@module 'blink.cmp'
  ---@type blink.cmp.Config
  opts = {
    appearance = {
      kind_icons = {
        Class = "󰠱",
        Interface = "",
        Module = "󰏗",
        Property = "󰜢",
        Unit = "󰑭",
        Value = "󰎠",
        Enum = "",
        Keyword = "󰌋",
        Snippet = "",
        File = "󰈙",
        Reference = "󰈇",
        EnumMember = "",
        Struct = "󰙅",
        Event = "",
        Operator = "󰆕",
        TypeParameter = "󰊄",
      },
    },

    completion = {
      documentation = {
        auto_show = true,
        auto_show_delay_ms = 250,
        window = { border = "rounded" },
      },
      ghost_text = { enabled = true },
      list = { selection = { auto_insert = false } },
      menu = {
        border = "rounded",
        draw = {
          treesitter = { "lsp" },
          columns = {
            { "kind_icon" },
            { "label", "label_description", gap = 1 },
            { "source_name" },
          },
        },
      },
    },

    signature = {
      enabled = true,
      window = { border = "rounded" },
    },
  },
}
