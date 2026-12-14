vim.diagnostic.config({
  float = {
    border = "rounded",
    source = true,
  },
  severity_sort = true,
  virtual_text = false,
})

local lsp_group = vim.api.nvim_create_augroup("azithro_lsp", { clear = true })
local highlight_group = vim.api.nvim_create_augroup("azithro_lsp_document_highlight", { clear = true })

-- Set the default once. Neovim keeps buffer overrides across client restarts.
vim.lsp.inlay_hint.enable(true)

local highlight_method = vim.lsp.protocol.Methods.textDocument_documentHighlight

local function has_other_highlighter(bufnr, client_id)
  for _, client in ipairs(vim.lsp.get_clients({ bufnr = bufnr, method = highlight_method })) do
    if client.id ~= client_id then
      return true
    end
  end
  return false
end

vim.api.nvim_create_autocmd("LspAttach", {
  group = lsp_group,
  callback = function(args)
    local client = vim.lsp.get_client_by_id(args.data.client_id)
    if not client then
      return
    end

    local bufnr = args.buf
    local map = function(mode, lhs, rhs, desc)
      vim.keymap.set(mode, lhs, rhs, { buffer = bufnr, desc = desc })
    end

    map("n", "K", vim.lsp.buf.hover, "LSP Hover")
    map("n", "<leader>rn", vim.lsp.buf.rename, "LSP Rename")
    map({ "n", "x" }, "<leader>ca", function()
      local ok, tiny_code_action = pcall(require, "tiny-code-action")
      if ok then
        tiny_code_action.code_action()
      else
        vim.lsp.buf.code_action()
      end
    end, "LSP Code Action")
    map("n", "[d", function()
      vim.diagnostic.jump({ count = -1, float = true })
    end, "Previous Diagnostic")
    map("n", "]d", function()
      vim.diagnostic.jump({ count = 1, float = true })
    end, "Next Diagnostic")
    map("n", "<leader>cd", vim.diagnostic.open_float, "Line Diagnostic")
    map("n", "<leader>cq", vim.diagnostic.setloclist, "Diagnostics Location List")

    if not client:supports_method(highlight_method, bufnr) or has_other_highlighter(bufnr, client.id) then
      return
    end
    vim.api.nvim_create_autocmd({ "CursorHold", "CursorHoldI" }, {
      group = highlight_group,
      buffer = bufnr,
      callback = vim.lsp.buf.document_highlight,
    })
    vim.api.nvim_create_autocmd({ "CursorMoved", "CursorMovedI" }, {
      group = highlight_group,
      buffer = bufnr,
      callback = vim.lsp.buf.clear_references,
    })
  end,
})

vim.api.nvim_create_autocmd("LspDetach", {
  group = lsp_group,
  callback = function(args)
    if has_other_highlighter(args.buf, args.data.client_id) then
      return
    end
    vim.api.nvim_clear_autocmds({ group = highlight_group, buffer = args.buf })
    if vim.api.nvim_buf_is_valid(args.buf) then
      vim.api.nvim_buf_call(args.buf, vim.lsp.buf.clear_references)
    end
  end,
})
