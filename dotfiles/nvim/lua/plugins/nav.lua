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
	-- document outline (right sidebar, treesitter-backed for markdown)
	{
		"hedyhli/outline.nvim",
		cmd = { "Outline", "OutlineOpen", "OutlineFocus", "OutlineClose" },
		keys = {
			{ "<leader>o", "<cmd>Outline<CR>", desc = "Toggle Outline" },
		},
		opts = {
			outline_window = {
				position = "right",
				width = 15,
				relative_width = true,
				auto_close = false,
				focus_on_open = true,
			},
			outline_items = {
				show_symbol_details = true,
				highlight_hovered_item = true,
				auto_set_cursor = true,
			},
			symbol_folding = {
				autofold_depth = 1,
				auto_unfold = { hovered = true },
			},
			preview_window = {
				auto_preview = false,
			},
			providers = {
				markdown = {
					filetypes = { "markdown" },
				},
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
