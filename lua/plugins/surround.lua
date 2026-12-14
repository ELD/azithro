return {
  "nvim-mini/mini.surround",
  version = "stable",
  main = "mini.surround",
  init = function()
    -- Otherwise mini.surround disables native s after the first surround edit.
    vim.keymap.set({ "n", "x" }, "s", "s", { desc = "Substitute" })
  end,
  keys = {
    { "sa", mode = { "n", "x" }, desc = "Add surrounding" },
    { "sd", desc = "Delete surrounding" },
    { "sr", desc = "Replace surrounding" },
  },
  opts = {
    mappings = { find = "", find_left = "", highlight = "", suffix_last = "", suffix_next = "" },
  },
}
