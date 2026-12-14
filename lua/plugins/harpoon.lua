local active_root

local function files()
  local harpoon = require("harpoon")
  local cwd = vim.fn.getcwd()
  local root = vim.fs.root(cwd, ".git") or cwd
  if root ~= active_root then
    -- Harpoon reads the project's data file at setup, not when its key changes.
    local select_file = require("harpoon.config").get_default_config().default.select
    local function project() return root end
    harpoon:setup({
      settings = { key = project, save_on_toggle = true },
      default = {
        get_root_dir = project,
        select = function(item, list, opts)
          -- Keep the menu relative, but open the same file from any subdirectory.
          local path = vim.fs.abspath(item.value, { cwd = root })
          select_file({ value = path, context = item.context }, list, opts)
        end,
      },
    })
    active_root = root
  end
  return harpoon:list()
end

local function step(direction)
  local list = files()
  local path = vim.api.nvim_buf_get_name(0)
  local _, index = list:get_by_value(vim.fs.relpath(active_root, path) or path)
  -- Direct jumps and menu selections don't advance Harpoon's internal index.
  local count = list:length()
  index = index or (direction == 1 and 0 or 1)
  for _ = 1, count do
    index = (index - 1 + direction) % count + 1
    if list:get(index) then return list:select(index) end
  end
end

local keys = {
  { "<leader>ha", function()
    if vim.bo.buftype == "" and vim.api.nvim_buf_get_name(0) ~= "" then files():add() end
  end, desc = "Add file to Harpoon" },
  { "<leader>hl", function() require("harpoon").ui:toggle_quick_menu(files()) end, desc = "Edit Harpoon list" },
  { "<leader>hp", function() step(-1) end, desc = "Previous Harpoon file" },
  { "<leader>hn", function() step(1) end, desc = "Next Harpoon file" },
}
for slot = 1, 4 do
  keys[#keys + 1] = {
    "<leader>" .. slot, function() files():select(slot) end, desc = "Harpoon file " .. slot,
  }
end

return {
  "ThePrimeagen/harpoon",
  version = "harpoon2",
  dependencies = { "nvim-lua/plenary.nvim" },
  keys = keys,
}
