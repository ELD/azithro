local M = {}

function M.enabled(bufnr)
  return not vim.g.azithro_autoformat_disabled and not vim.b[bufnr or 0].azithro_autoformat_disabled
end

function M.toggle_buffer(bufnr)
  bufnr = bufnr or vim.api.nvim_get_current_buf()
  local disabled = not vim.b[bufnr].azithro_autoformat_disabled
  vim.b[bufnr].azithro_autoformat_disabled = disabled
  local message = "Format on save (buffer): " .. (disabled and "disabled" or "enabled")
  if not disabled and vim.g.azithro_autoformat_disabled then
    message = message .. " (session disabled)"
  end
  vim.notify(message, vim.log.levels.INFO)
end

function M.toggle_session()
  local disabled = not vim.g.azithro_autoformat_disabled
  vim.g.azithro_autoformat_disabled = disabled
  vim.notify("Format on save (session): " .. (disabled and "disabled" or "enabled; buffer exclusions still apply"),
    vim.log.levels.INFO)
end

function M.on_save(bufnr)
  if not M.enabled(bufnr) then
    return nil
  end
  local filetype = vim.bo[bufnr].filetype
  return {
    async = false,
    lsp_format = (filetype == "c" or filetype == "cpp") and "never" or "fallback",
    timeout_ms = 1000,
  }
end

return M
