return {
  "folke/lazydev.nvim",
  ft = "lua",
  opts = {
    enabled = function(root)
      return not (vim.uv.fs_stat(root .. "/.luarc.json") or vim.uv.fs_stat(root .. "/.luarc.jsonc"))
    end,
  },
}
