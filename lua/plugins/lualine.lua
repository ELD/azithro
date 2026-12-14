local function lsp_clients()
  local names = {}
  for _, client in ipairs(vim.lsp.get_clients({ bufnr = 0 })) do
    if client.name ~= "null-ls" then
      table.insert(names, client.name)
    end
  end
  table.sort(names)
  return #names > 0 and table.concat(names, ",") or "no lsp"
end

local function formatter_status()
  local ok, conform = pcall(require, "conform")
  if not ok then return "" end

  local names = {}
  for _, formatter in ipairs(conform.list_formatters(0)) do
    if formatter.available then
      table.insert(names, formatter.name)
    end
  end
  table.sort(names)
  return table.concat(names, ",")
end

return {
  "nvim-lualine/lualine.nvim",
  dependencies = { "nvim-tree/nvim-web-devicons" },
  event = "VeryLazy",
  init = function()
    vim.o.laststatus = 3
  end,
  opts = {
    options = {
      component_separators = "",
      disabled_filetypes = { statusline = { "alpha", "dashboard", "snacks_dashboard" } },
      globalstatus = true,
      section_separators = { left = "", right = "" },
    },
    sections = {
      lualine_a = { "mode" },
      lualine_b = {
        {
          "filename",
          newfile_status = true,
          path = 1,
          symbols = { modified = " ●", readonly = " " },
        },
        { "branch", icon = "" },
        "diff",
      },
      lualine_c = {
        {
          "diagnostics",
          sources = { "nvim_diagnostic" },
          symbols = { error = "E:", warn = "W:", info = "I:", hint = "H:" },
        },
      },
      lualine_x = {
        { lsp_clients, icon = "" },
        { formatter_status, icon = "󰉢" },
        "filetype",
      },
      lualine_y = { "progress" },
      lualine_z = { "location" },
    },
    inactive_sections = {
      lualine_b = { { "filename", path = 1 } },
      lualine_c = {},
    },
    extensions = { "mason", "oil", "quickfix", "trouble" },
  },
}
