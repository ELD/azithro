local map = vim.keymap.set

map("n", "<C-c>", "<CMD>noh<CR>", { desc = "Clear search highlight" })
map("n", "<C-d>", "<C-d>zz", { desc = "Scroll down and center" })
map("n", "<C-u>", "<C-u>zz", { desc = "Scroll up and center" })
map("n", "n", "nzzzv", { desc = "Next search match and center" })
map("n", "N", "Nzzzv", { desc = "Previous search match and center" })
-- Keep Neovim's [d and ]d for all severities, including standalone linters.
map("n", "[e", function()
  vim.diagnostic.jump({ count = -vim.v.count1, severity = vim.diagnostic.severity.ERROR })
end, { desc = "Previous error" })
map("n", "]e", function()
  vim.diagnostic.jump({ count = vim.v.count1, severity = vim.diagnostic.severity.ERROR })
end, { desc = "Next error" })
map("n", "<leader>cd", function() vim.diagnostic.open_float({ scope = "line" }) end,
  { desc = "Show line diagnostics" })
map("n", "<leader>cq", vim.diagnostic.setloclist, { desc = "Buffer diagnostics to location list" })

map({ "n", "x" }, "<C-Space>", function()
  if vim.treesitter.get_parser() then vim.treesitter.select("parent") end
end, { desc = "Expand syntax selection" })
map("n", "<leader>ut", function()
  if vim.fn.exists(":Undotree") == 0 then vim.cmd.packadd("nvim.undotree") end
  vim.cmd.Undotree()
end, { desc = "Toggle undo tree" })

local function move_selection(down)
  return function()
    local anchor, cursor = vim.fn.line("v"), vim.fn.line(".")
    local first, last = math.min(anchor, cursor), math.max(anchor, cursor)
    local distance = math.min(vim.v.count1, down and vim.fn.line("$") - last or first - 1)
    if distance == 0 then return "" end
    -- :move inserts after the target line, including line zero at the top.
    local target = down and last + distance or first - distance - 1
    return "<Esc><Cmd>'<,'>move " .. target .. "<CR>gv=gv"
  end
end

map("x", "J", move_selection(true), { expr = true, desc = "Move selection down" })
map("x", "<Plug>(AzithroMoveUp)", move_selection(false), { expr = true, desc = "Move selection up" })
map("x", "K", "<Plug>(AzithroMoveUp)", { desc = "Move selection up" })
map("x", "<", "<gv", { desc = "Unindent and reselect" })
map("x", ">", ">gv", { desc = "Indent and reselect" })

-- Visual P preserves the source register even with 'clipboard' set to unnamedplus.
map("x", "p", "P", { desc = "Paste without replacing clipboard" })
map("x", "<leader>p", "P", { desc = "Paste without replacing clipboard" })
map({ "n", "x" }, "<leader>D", '"_d', { desc = "Delete without replacing clipboard" })
for _, key in ipairs({ "x", "X" }) do
  map("n", key, function()
    local reg = vim.v.register
    return (reg == '"' or reg == "+") and '"_' .. key or key
  end, { expr = true, desc = "Delete character without replacing clipboard" })
end

map("n", "<leader>sr", function()
  local ok, word = pcall(vim.fn.expand, "<cword>")
  if not ok or word == "" then return "" end
  local pattern = [[\V\<]] .. vim.fn.escape(word, [[\/]]) .. [[\>]]
  return vim.keycode(":<C-u>") .. "%s/" .. pattern .. "//gI" .. vim.keycode("<Left><Left><Left>")
end, { expr = true, replace_keycodes = false, desc = "Replace word in buffer" })

map("n", "<leader>cp", function()
  local path = vim.fn.expand("%:~")
  if path == "" then
    vim.notify("Buffer has no file path", vim.log.levels.WARN)
    return
  end
  local reg = vim.v.register == '"' and "+" or vim.v.register
  if (reg == "+" or reg == "*") and vim.fn.has("clipboard") == 0 then
    vim.notify("Clipboard unavailable. Use a named register, e.g. \"a<leader>cp", vim.log.levels.WARN)
    return
  end
  local ok, result = pcall(vim.fn.setreg, reg, path)
  if not ok or result ~= 0 then
    vim.notify("Cannot write to register " .. reg, vim.log.levels.WARN)
    return
  end
  vim.notify("Copied " .. path)
end, { desc = "Copy file path" })

map("n", "<leader>pp", function() Snacks.picker.projects() end, { desc = "Choose project" })
map("n", "<leader>ps", function() require("config.sessions").save_current() end, { desc = "Save project session" })
map("n", "<leader>pr", function() require("config.sessions").restore_current() end, { desc = "Restore project session" })

map("n", "<leader>wv", "<C-w>v", { desc = "Split vertically" })
map("n", "<leader>wh", "<C-w>s", { desc = "Split horizontally" })
map("n", "<leader>we", "<C-w>=", { desc = "Equalize windows" })
map("n", "<leader>wx", "<C-w>c", { desc = "Close window" })

map("n", "<leader>To", "<Cmd>tabnew<CR>", { desc = "New tab" })
map("n", "<leader>Tf", "<Cmd>tab split<CR>", { desc = "Open buffer in new tab" })
map("n", "<leader>Tx", "<Cmd>tabclose<CR>", { desc = "Close tab" })
map("n", "<leader>Tn", "gt", { desc = "Next tab" })
map("n", "<leader>Tp", "gT", { desc = "Previous tab" })
map("n", "<leader>bn", function() vim.cmd.bnext({ count = vim.v.count1 }) end, { desc = "Next buffer" })
map("n", "<leader>bp", function() vim.cmd.bprevious({ count = vim.v.count1 }) end, { desc = "Previous buffer" })
