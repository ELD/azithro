return {
  "saecki/crates.nvim",
  sem_version = "^0.7",
  event = { "BufReadPre Cargo.toml", "BufNewFile Cargo.toml" },
  config = function()
    local crates = require("crates")
    -- Taplo handles TOML language features. Attach on new manifests too.
    crates.setup({ lsp = { enabled = false }, autoload = false })
    vim.api.nvim_create_autocmd({ "BufReadPost", "BufNewFile" }, {
      group = vim.api.nvim_create_augroup("azithro_crates", { clear = true }),
      pattern = "Cargo.toml",
      callback = function(args)
        local function map(key, action, desc)
          vim.keymap.set("n", "<leader>c" .. key, action, { buffer = args.buf, desc = desc })
        end
        map("v", crates.show_versions_popup, "Show crate versions")
        map("F", crates.show_features_popup, "Edit crate features")
        map("u", crates.update_crate, "Update compatible crate")
        map("U", crates.upgrade_crate, "Upgrade crate")
        crates.update(args.buf)
      end,
    })
  end,
}
