local map = vim.keymap.set

local function picker(source)
  return function() Snacks.picker[source]() end
end

local function code_action()
  if vim.bo.filetype == "rust" and vim.fn.exists(":RustLsp") == 2 then
    if vim.fn.mode():match("^[vV\22]") then
      -- Rustaceanvim reads the '< and '> marks for ranged commands.
      vim.cmd.normal({ vim.keycode("<Esc>"), bang = true })
      return vim.cmd("'<,'>RustLsp codeAction")
    end
    return vim.cmd("RustLsp codeAction")
  end
  local ok, tiny = pcall(require, "tiny-code-action")
  if ok then tiny.code_action() else vim.lsp.buf.code_action() end
end

local maps = {
  { "<leader>cE", function(client) return client.name == "eslint" end,
    function() vim.cmd.LspEslintFixAll() end, "ESLint Fix All" },
  { "gd", "textDocument/definition", picker("lsp_definitions"), "Go to definition" },
  { "gD", "textDocument/declaration", picker("lsp_declarations"), "Go to declaration" },
  { "grr", "textDocument/references", picker("lsp_references"), "References" },
  { "gI", "textDocument/implementation", picker("lsp_implementations"), "Go to implementation" },
  { "gy", "textDocument/typeDefinition", picker("lsp_type_definitions"), "Go to type definition" },
  { "gai", "textDocument/prepareCallHierarchy", picker("lsp_incoming_calls"), "Incoming calls" },
  { "gao", "textDocument/prepareCallHierarchy", picker("lsp_outgoing_calls"), "Outgoing calls" },
  { "<leader>ss", "textDocument/documentSymbol", picker("lsp_symbols"), "Document symbols" },
  { "<leader>sS", "workspace/symbol", picker("lsp_workspace_symbols"), "Workspace symbols" },
  { "<leader>rn", "textDocument/rename", vim.lsp.buf.rename, "Rename symbol" },
  { "<leader>ca", "textDocument/codeAction", code_action, "Code action" },
  { "<leader>ca", "textDocument/codeAction", code_action, "Code action", "x" },
  { "[[", "textDocument/documentHighlight", function() Snacks.words.jump(-vim.v.count1) end, "Previous reference" },
  { "]]", "textDocument/documentHighlight", function() Snacks.words.jump(vim.v.count1) end, "Next reference" },
}

local function update(args)
  -- LspDetach fires while the departing client is still listed.
  local leaving = args.event == "LspDetach" and args.data.client_id
  local clients = vim.lsp.get_clients({ bufnr = args.buf })
  local function supports(method)
    for _, client in ipairs(clients) do
      if client.id ~= leaving then
        if type(method) == "function" then
          if method(client) then return true end
        elseif client:supports_method(method, args.buf) then
          return true
        end
      end
    end
    return false
  end

  vim.api.nvim_buf_call(args.buf, function()
    -- Go and Rust, for example, already have filetype-local [[ and ]] motions.
    local saved = vim.b.azithro_lsp_maps or {}
    for _, entry in ipairs(maps) do
      local lhs, method, rhs, desc, mode = unpack(entry)
      mode = mode or "n"
      local key = mode .. lhs
      local current = vim.fn.maparg(lhs, mode, false, true)
      if supports(method) then
        if saved[key] == nil then
          saved[key] = current.buffer == 1 and current or false
          map(mode, lhs, rhs, { buffer = args.buf, desc = desc })
        end
      elseif saved[key] ~= nil then
        if current.callback == rhs then
          vim.keymap.del(mode, lhs, { buffer = args.buf })
          if saved[key] then vim.fn.mapset(mode, false, saved[key]) end
        end
        saved[key] = nil
      end
    end
    vim.b.azithro_lsp_maps = saved
    -- Neovim installs K before LspAttach. Leave custom hover mappings alone.
    if leaving and not supports("textDocument/hover") then
      local hover = vim.fn.maparg("K", "n", false, true)
      if hover.buffer == 1 and hover.desc == "vim.lsp.buf.hover()" then
        vim.keymap.del("n", "K", { buffer = args.buf })
      end
    end
    if leaving and not supports("textDocument/documentHighlight") then
      vim.lsp.buf.clear_references()
    end
  end)
end

vim.api.nvim_create_autocmd({ "LspAttach", "LspDetach" }, {
  group = vim.api.nvim_create_augroup("azithro_lsp", { clear = true }),
  callback = update,
})

local function manage(action)
  local buf = vim.api.nvim_get_current_buf()
  local clients = vim.lsp.get_clients({ bufnr = buf })
  local function apply(client)
    if not client or not vim.lsp.buf_is_attached(buf, client.id) then return end
    if action == "Stop" then
      client:stop()
    elseif client._restart then
      -- :lsp restart NAME would restart every project with that server name.
      client:_restart()
    else
      vim.notify("This Neovim cannot restart an individual client", vim.log.levels.WARN)
    end
  end
  if #clients == 0 then
    vim.notify("No LSP client attached to this buffer")
  elseif #clients == 1 then
    apply(clients[1])
  else
    vim.ui.select(clients, {
      prompt = action .. " LSP client",
      format_item = function(client)
        return ("%s #%d  %s"):format(client.name, client.id, client.root_dir or "(single file)")
      end,
    }, apply)
  end
end

local function available(method, feature)
  if #vim.lsp.get_clients({ bufnr = 0, method = method }) > 0 then return true end
  vim.notify("No attached LSP client supports " .. feature)
  return false
end

map("n", "<leader>li", function()
  if #vim.lsp.get_clients({ bufnr = 0 }) == 0 then
    return vim.notify("No LSP client attached to this buffer")
  end
  Snacks.picker.lsp_config({ attached = 0 })
end, { desc = "Attached LSP clients and roots" })
map("n", "<leader>lh", "<Cmd>checkhealth vim.lsp<CR>", { desc = "Check LSP health" })
map("n", "<leader>lr", function() manage("Restart") end, { desc = "Restart LSP client" })
map("n", "<leader>ls", function() manage("Stop") end, { desc = "Stop LSP client" })
map("n", "<leader>ll", function() vim.cmd.split(vim.fn.fnameescape(vim.lsp.log.get_filename())) end,
  { desc = "Open LSP log" })
map("n", "<leader>lc", function()
  if available("textDocument/codeLens", "code lenses") then vim.lsp.codelens.run() end
end, { desc = "Run code lens" })
map("n", "<leader>lC", function()
  if not available("textDocument/codeLens", "code lenses") then return end
  local filter = { bufnr = 0 }
  local enable = not vim.lsp.codelens.is_enabled(filter)
  vim.lsp.codelens.enable(enable, filter)
  vim.notify("Code lenses (buffer): " .. (enable and "enabled" or "disabled"))
end, { desc = "Toggle buffer code lenses" })
map("n", "<leader>lp", function()
  if available("textDocument/definition", "definitions") then
    Snacks.picker.lsp_definitions({ auto_confirm = false, include_current = true })
  end
end, { desc = "Preview definition" })
