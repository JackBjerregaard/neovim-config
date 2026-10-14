return {
	"stevearc/conform.nvim",
	event = { "BufReadPre", "BufNewFile" },
	config = function()
		local conform = require("conform")
		conform.setup({
			formatters_by_ft = {
				-- Web Development
				javascript = { "prettier" },
				typescript = { "prettier" },
				javascriptreact = { "prettier" },
				typescriptreact = { "prettier" },
				svelte = { "prettier" },
				css = { "prettier" },
				scss = { "prettier" },
				sass = { "prettier" },
				less = { "prettier" },
				html = { "prettier" },
				json = { "prettier" },
				yaml = { "prettier" },
				markdown = { "prettier" },
				graphql = { "prettier" },
				liquid = { "prettier" },

				-- SQL
				sql = { "sqlfluff" },

				-- Python
				python = { "isort", "black" },

				-- Lua
				lua = { "stylua" },

				-- C/C++
				c = { "clang-format" },
				cpp = { "clang-format" },

				-- C#
				cs = { "csharpier" },

				-- F#
				fsharp = { "fantomas" },

				-- Go (organize imports first, then apply stricter gofmt rules)
				go = { "goimports", "gofumpt" },

				-- Fasto
				fasto = { "fasto_format" },
			},
			formatters = {
				fasto_format = {
					command = vim.fn.stdpath("config") .. "/bin/fasto-format",
					stdin = true,
				},
				sqlfluff = {
					args = { "fix", "--dialect", "postgres", "-" },
					require_cwd = false,
				},
			},
			-- Manual formatting only. Use <leader>fm.
		})

		vim.keymap.set({ "n", "v" }, "<leader>fm", function()
			conform.format({
				lsp_format = "fallback",
				async = false,
				timeout_ms = 5000,
			})
		end, { desc = "Format file or range (in visual mode)" })
	end,
}
