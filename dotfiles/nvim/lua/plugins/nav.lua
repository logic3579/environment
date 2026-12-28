return {
	-- lazy.nvim merges these navigation options with the Snacks setup in ui.lua.
	{
		"folke/snacks.nvim",
		---@type snacks.Config
		opts = {
			picker = {
				enabled = true,
				sources = { files = { hidden = true } },
			},
			explorer = { enabled = true },
			words = { enabled = true },
			rename = { enabled = true },
		},
		keys = {
			{
				"<leader>ff",
				function()
					Snacks.picker.files()
				end,
				desc = "Find files",
			},
			{
				"<leader>fg",
				function()
					Snacks.picker.grep()
				end,
				desc = "Grep files",
			},
			{
				"<leader>f/",
				function()
					Snacks.picker.lines()
				end,
				desc = "Search current buffer",
			},
			{
				"<leader>fb",
				function()
					Snacks.picker.buffers()
				end,
				desc = "Buffers",
			},
			{
				"<leader>fh",
				function()
					Snacks.picker.help()
				end,
				desc = "Help tags",
			},
			{
				"<leader>e",
				function()
					Snacks.explorer()
				end,
				desc = "Toggle file explorer",
			},
			{
				"<leader>o",
				function()
					if vim.bo.filetype == "markdown" then
						vim.cmd.normal("gO") -- Use Neovim's Markdown table of contents.
					elseif #vim.lsp.get_clients({ bufnr = 0, method = "textDocument/documentSymbol" }) > 0 then
						Snacks.picker.lsp_symbols()
					else
						Snacks.picker.treesitter()
					end
				end,
				desc = "Document symbols or headings",
			},
			{
				"]]",
				function()
					Snacks.words.jump(1, true)
				end,
				desc = "Next Reference",
			},
			{
				"[[",
				function()
					Snacks.words.jump(-1, true)
				end,
				desc = "Prev Reference",
			},
			{
				"<leader>cr",
				function()
					Snacks.rename.rename_file()
				end,
				desc = "Rename File (LSP-aware)",
			},
		},
	},
	-- session
	{
		"rmagatti/auto-session",
		lazy = false,
		keys = {
			{ "<leader>sw", "<cmd>AutoSession save<CR>", desc = "Session Save" },
			{ "<leader>ss", "<cmd>AutoSession search<CR>", desc = "Session Search" },
			{ "<leader>sp", "<cmd>AutoSession purgeOrphaned<CR>", desc = "Session PurgeOrphaned" },
			{ "<leader>sq", "<cmd>qa<CR>", desc = "Quit All" },
		},
		opts = {
			auto_save = false,
			suppressed_dirs = { "/", "~/", "~/Projects", "~/Downloads" },
			session_lens = { picker = "snacks" },
		},
	},
}
