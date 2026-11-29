-- INFO: Perform actions that pertain to modifying or navigating files.

return {
	{
		'stevearc/oil.nvim',
		opts = {
			float = {
				padding = 4,
			},
			view_options = {
				show_hidden = true,
				is_always_hidden = function(name, _)
					return name == "__pycache__"
				end,
			}
		},
		dependencies = { "nvim-tree/nvim-web-devicons" },
	},
	{ -- TODO: Consider dropping this
		'echasnovski/mini.pairs',
		version = false,
		config = true,
	},
	{          -- TODO: Probably remove
		"folke/trouble.nvim",
		opts = {
			filters = {
				public = function(item)
					return require("config.symbol_visibility").is_public(item)
				end,
			},
			modes = {
				-- merged with Trouble's default symbol-kind filter
				symbols = { filter = { public = true } },
			},
		},
		cmd = "Trouble",
		keys = {
			{
				"<leader>xx",
				"<cmd>Trouble diagnostics toggle<cr>",
				desc = "Diagnostics (Trouble)",
			},
			{
				"<leader>xX",
				"<cmd>Trouble diagnostics toggle filter.buf=0<cr>",
				desc = "Buffer Diagnostics (Trouble)",
			},
			{
				"<leader>cs",
				"<cmd>Trouble symbols toggle focus=false<cr>",
				desc = "Symbols (Trouble)",
			},
			{
				"<leader>cl",
				"<cmd>Trouble lsp toggle focus=false win.position=right<cr>",
				desc = "LSP Definitions / references / ... (Trouble)",
			},
			{
				"<leader>xL",
				"<cmd>Trouble loclist toggle<cr>",
				desc = "Location List (Trouble)",
			},
			{
				"<leader>xQ",
				"<cmd>Trouble qflist toggle<cr>",
				desc = "Quickfix List (Trouble)",
			},
		},
	},
}
