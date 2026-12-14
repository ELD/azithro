return {
  "mfussenegger/nvim-lint",
  event = { "BufReadPost", "BufNewFile" },
  config = function()
    local lint = require("lint")
    local tools = require("config.tools")

    for _, name in ipairs(tools.linters) do
      lint.linters[name].cmd = function() return tools.command(name) end
    end

    lint.linters_by_ft = {
      dockerfile = { "hadolint" },
      markdown = { "markdownlint-cli2" },
      sh = { "shellcheck" },
    }

    vim.api.nvim_create_autocmd("BufWritePost", {
      group = vim.api.nvim_create_augroup("azithro_lint", { clear = true }),
      callback = function() lint.try_lint() end,
    })
  end,
}
