return {
	"romus204/tree-sitter-manager.nvim",
	config = function()
		vim.treesitter.language.register("bash", "zsh")
		vim.treesitter.language.register("json", "jsonc")
		local languages = {}
		local stitchr = require("config.runtime").stitchr_path
		if stitchr then
			if vim.fn.isdirectory(stitchr) == 1 and vim.fn.filereadable(stitchr .. "/grammar.js") == 1 then
				vim.treesitter.language.register("stitchr", "stitchr")
				vim.filetype.add({ extension = { stitchr = "stitchr" } })
				languages.stitchr = {
					install_info = {
						url = "file://" .. stitchr,
						location = ".",
						queries = "queries/stitchr",
					},
					filetype = "stitchr",
				}
			else
				vim.notify("Azithro: Stitchr grammar checkout not found: " .. stitchr, vim.log.levels.WARN)
			end
		end

		local parsers = {
			"bash", "css", "graphql", "html", "http",
			"javascript", "json", "lua", "markdown", "markdown_inline", "nix", "rust", "toml",
			"tsx", "typescript", "vim", "vimdoc", "yaml", "zig",
		}
		vim.list_extend(parsers, require("config.languages.go").parsers)
		vim.list_extend(parsers, require("config.languages.haskell").parsers)
		require("tree-sitter-manager").setup({
			ensure_installed = parsers,
			languages = languages,
			auto_install = true,
			highlight = true,
		})
	end,
}
