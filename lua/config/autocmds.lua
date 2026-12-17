local editing_group = vim.api.nvim_create_augroup("azithro_editing", { clear = true })

vim.filetype.add({ extension = { gotmpl = "gotmpl" } })
vim.api.nvim_create_autocmd("FileType", {
  group = editing_group,
  pattern = { "go", "gomod" },
  callback = function(args) require("config.go_actions").attach(args.buf) end,
})

-- Restore during the read so jumps to a definition or :edit +line take precedence.
vim.api.nvim_create_autocmd("BufReadPost", {
  group = editing_group,
  callback = function(args)
    local ft = vim.bo.filetype
    if vim.bo.buftype ~= "" or vim.wo.diff or ft == "gitcommit" or ft == "gitrebase" then
      return
    end
    local cursor = vim.api.nvim_win_get_cursor(0)
    if cursor[1] ~= 1 or cursor[2] ~= 0 then
      return
    end
    local mark = vim.api.nvim_buf_get_mark(args.buf, '"')
    if mark[1] > 0 and mark[1] <= vim.api.nvim_buf_line_count(args.buf) then
      vim.api.nvim_win_set_cursor(0, mark)
    end
  end,
})

vim.api.nvim_create_autocmd("TextYankPost", {
  group = editing_group,
  callback = function() vim.hl.hl_op() end,
})

vim.api.nvim_create_autocmd("FileType", {
  group = editing_group,
  pattern = { "markdown", "tex", "plaintex" },
  callback = function()
    vim.opt_local.formatoptions:remove({ "c", "r", "o" })
  end,
})

vim.diagnostic.config({
  float = {
    border = "rounded",
    source = true,
  },
  severity_sort = true,
  signs = { severity = { min = vim.diagnostic.severity.WARN } },
  underline = { severity = { min = vim.diagnostic.severity.WARN } },
  -- Tiny Inline Diagnostic displays messages on the current line.
  virtual_text = false,
})

-- Set the default once. Neovim keeps buffer overrides across client restarts.
vim.lsp.inlay_hint.enable(true)

-- Snacks Words requests highlights once, but Neovim appends each client's reply.
local highlight = vim.lsp.handlers["textDocument/documentHighlight"]
vim.lsp.handlers["textDocument/documentHighlight"] = function(err, result, ctx, config)
  if result and #result > 0 and vim.lsp.buf_is_attached(ctx.bufnr, ctx.client_id) then
    vim.lsp.util.buf_clear_references(ctx.bufnr)
    highlight(err, result, ctx, config)
  end
end
