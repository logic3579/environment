return {
	-- Solarized Dark
	{
		"maxmx03/solarized.nvim",
		lazy = false,
		priority = 1000,
		---@type solarized.config
		opts = {
			transparent = { enabled = true },
			styles = { comments = { italic = true } },
		},
		config = function(_, opts)
			vim.o.background = "dark"
			require("solarized").setup(opts)
			vim.cmd.colorscheme("solarized")
		end,
	},
	-- QoL: vim.ui.input/notify UI, bigfile/quickfile perf guards
	{
		"folke/snacks.nvim",
		priority = 1000,
		lazy = false,
		---@type snacks.Config
		opts = {
			bigfile = { enabled = true },
			input = { enabled = true },
			notifier = { enabled = true, timeout = 3000 },
			quickfile = { enabled = true },
			scope = { enabled = true },
			indent = { enabled = false },
		},
		keys = {
			{
				"<leader>nh",
				function()
					Snacks.notifier.show_history()
				end,
				desc = "Notification History",
			},
			{
				"<leader>nd",
				function()
					Snacks.notifier.hide()
				end,
				desc = "Dismiss Notifications",
			},
		},
	},
	-- statusline
	{
		"nvim-lualine/lualine.nvim",
		dependencies = { "nvim-tree/nvim-web-devicons" },
		opts = { options = { theme = "solarized_dark" } },
	},
	-- in-buffer markdown rendering (headings, lists, code blocks, tables)
	{
		"MeanderingProgrammer/render-markdown.nvim",
		dependencies = {
			"nvim-treesitter/nvim-treesitter",
			"nvim-tree/nvim-web-devicons",
		},
		ft = { "markdown" },
		opts = {},
	},
	-- show keybindings
	{
		"folke/which-key.nvim",
		event = "VeryLazy",
		opts = {
			preset = "classic",
			spec = {
				{ "<leader>c", group = " Code", mode = { "n", "x" } },
				{ "<leader>d", group = " Diagnosis", mode = { "n", "v" } },
				{ "<leader>f", group = " Find | File" },
				{ "<leader>s", group = " Session" },
				{ "<leader><tab>", group = " Tab" },
				{ "<leader>w", group = " Windows" },
			},
		},
		keys = {
			{
				"<leader>?",
				function()
					require("which-key").show({ global = false })
				end,
				desc = "Buffer Local Keymaps (which-key)",
			},
		},
	},
}
