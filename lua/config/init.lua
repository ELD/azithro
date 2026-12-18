-- Do not rely on startup defaults: native vim.pack confirmation highlighting
-- lives in ftplugin/nvim-pack.lua (not in syntax files or Tree-sitter queries).
vim.cmd("filetype plugin indent on")

require("config.autocmds")
require("config.editor")
require("config.keymaps")
require("config.lsp_keymaps")

vim.api.nvim_create_user_command("AzithroHealth", function()
  require("config.health").show()
end, { desc = "Inspect Azithro deployment and tool paths" })

for _, name in ipairs({ "NpmScript", "Just", "Lazysql" }) do
  vim.api.nvim_create_user_command("Azithro" .. name, function(opts)
    require("config.tasks").run(name, opts.args)
  end, { nargs = "?", complete = "dir", desc = "Run " .. name .. " in a project directory" })
end
