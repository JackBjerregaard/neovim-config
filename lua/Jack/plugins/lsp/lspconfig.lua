return {
  "neovim/nvim-lspconfig",
  event = { "BufReadPre", "BufNewFile" },
  dependencies = {
    "hrsh7th/cmp-nvim-lsp",
    { "antosha417/nvim-lsp-file-operations", config = true },
    {
      "folke/lazydev.nvim",
      ft = "lua",
      opts = {
        library = {
          { path = "${3rd}/luv/library", words = { "vim%.uv" } },
        },
      },
    },
  },
  config = function()
    local cmp_nvim_lsp = require("cmp_nvim_lsp")
    local keymap = vim.keymap
    
    vim.api.nvim_create_autocmd("LspAttach", {
      group = vim.api.nvim_create_augroup("UserLspConfig", {}),
      callback = function(ev)
        local client = vim.lsp.get_client_by_id(ev.data.client_id)
        if client and client.name == "fsautocomplete" then
          -- FSAC can return noisy semantic-token errors before a file has check results.
          client.server_capabilities.semanticTokensProvider = nil
        end

        local opts = { buf = ev.buf, silent = true }
        
        -- Navigation keybinds
        opts.desc = "Show all references to symbol under cursor"
        keymap.set("n", "gR", function() Snacks.picker.lsp_references() end, opts)

        opts.desc = "Jump to declaration of symbol"
        keymap.set("n", "gD", vim.lsp.buf.declaration, opts)

        opts.desc = "Jump to definition of symbol"
        keymap.set("n", "gd", function() Snacks.picker.lsp_definitions() end, opts)

        opts.desc = "Show implementations of interface/abstract class"
        keymap.set("n", "gi", function() Snacks.picker.lsp_implementations() end, opts)

        opts.desc = "Jump to type definition"
        keymap.set("n", "gt", function() Snacks.picker.lsp_type_definitions() end, opts)
        
        -- Code action keybinds
        opts.desc = "Show available code actions (quick fixes/refactors)"
        keymap.set({ "n", "v" }, "<leader>ca", vim.lsp.buf.code_action, opts)
        
        opts.desc = "Rename symbol across entire project"
        keymap.set("n", "<leader>rn", vim.lsp.buf.rename, opts)
        
        -- Diagnostic keybinds
        opts.desc = "Show all diagnostics in current buffer"
        keymap.set("n", "<leader>D", function() Snacks.picker.diagnostics_buffer() end, opts)
        
        opts.desc = "Show diagnostic for current line in floating window"
        keymap.set("n", "<leader>d", vim.diagnostic.open_float, opts)
        
        opts.desc = "Jump to previous diagnostic (error/warning/hint)"
        keymap.set("n", "[d", function()
          vim.diagnostic.jump({ count = -1 })
        end, opts)
        
        opts.desc = "Jump to next diagnostic (error/warning/hint)"
        keymap.set("n", "]d", function()
          vim.diagnostic.jump({ count = 1 })
        end, opts)

        opts.desc = "Toggle all diagnostics on/off"
        keymap.set("n", "<leader>td", function()
          vim.diagnostic.enable(not vim.diagnostic.is_enabled())
        end, opts)

        -- Documentation keybind
        opts.desc = "Show documentation/signature help for symbol under cursor"
        keymap.set("n", "K", vim.lsp.buf.hover, opts)
        
        -- Utility keybind
        opts.desc = "Restart LSP server for current buffer"
        keymap.set("n", "<leader>rs", function()
          vim.cmd("lsp restart")
        end, opts)
      end,
    })
    
    -- Enable autocompletion capabilities
    local capabilities = cmp_nvim_lsp.default_capabilities()
    
    local warnings_visible = false

    local function apply_diagnostic_config()
      local severity_filter = warnings_visible and nil or { min = vim.diagnostic.severity.ERROR }

      vim.diagnostic.config({
        virtual_text = warnings_visible and true or { severity = severity_filter },
        underline = warnings_visible and true or { severity = severity_filter },
        signs = warnings_visible and {
          text = {
            [vim.diagnostic.severity.ERROR] = "E",
            [vim.diagnostic.severity.WARN] = "W",
            [vim.diagnostic.severity.HINT] = "H",
            [vim.diagnostic.severity.INFO] = "I",
          },
        } or {
          text = {
            [vim.diagnostic.severity.ERROR] = "E",
          },
          severity = severity_filter,
        },
        update_in_insert = false,  -- Don't show diagnostics while typing
        severity_sort = true,      -- Sort by severity (errors first)
      })
    end

    -- Configure diagnostic display (warnings off by default)
    apply_diagnostic_config()

    -- Toggle warnings (keep errors visible)
    vim.keymap.set("n", "<leader>tw", function()
      warnings_visible = not warnings_visible
      apply_diagnostic_config()
    end, { desc = "Toggle warning diagnostics (keep errors)" })

    -- Apply default configuration to all LSP servers
    vim.lsp.config("*", {
      capabilities = capabilities,
    })
    
    -- 🌐 Web Development
    vim.lsp.enable("ts_ls")        -- TypeScript/JavaScript
    vim.lsp.enable("html")         -- HTML
    vim.lsp.enable("cssls")        -- CSS
    vim.lsp.enable("tailwindcss")  -- Tailwind CSS
    
    vim.lsp.config("emmet_ls", {
      filetypes = { "html", "typescriptreact", "javascriptreact", "css", "sass", "scss", "less" },
    })

    vim.lsp.enable("emmet_ls")

    -- 🗄️ SQL
    vim.lsp.enable("sqlls")
    
    local function find_python_venv(root_dir)
      local candidates = { ".venv", "venv", "env" }
      for _, name in ipairs(candidates) do
        local python_path = vim.fs.joinpath(root_dir, name, "bin", "python")
        if vim.uv.fs_stat(python_path) then
          return name
        end
      end
      return nil
    end

    local function python_venv_settings(root_dir, venv)
      return {
        python = {
          venvPath = root_dir,
          venv = venv,
          pythonPath = vim.fs.joinpath(root_dir, venv, "bin", "python"),
          analysis = {
            extraPaths = { root_dir },
          },
        },
      }
    end

    local function apply_python_venv_settings(client)
      local root_dir = client.config.root_dir or vim.uv.cwd()
      local venv = find_python_venv(root_dir)
      if not venv then
        return
      end

      local settings = python_venv_settings(root_dir, venv)
      client.config.settings = vim.tbl_deep_extend("force", client.config.settings or {}, settings)

      if client.settings then
        client.settings.python = vim.tbl_deep_extend("force", client.settings.python or {}, settings.python)
      end

      client:notify("workspace/didChangeConfiguration", { settings = nil })
    end

    -- 🐍 Python
    vim.lsp.config("pyright", {
      before_init = function(_, config)
        local root_dir = config.root_dir or vim.uv.cwd()
        local venv = find_python_venv(root_dir)
        if not venv then
          return
        end

        config.settings = vim.tbl_deep_extend("force", config.settings or {}, python_venv_settings(root_dir, venv))
      end,
      on_init = function(client)
        apply_python_venv_settings(client)
      end,
    })
    vim.lsp.enable("pyright")
    
    -- 🔧 C / C++
    vim.lsp.enable("clangd")
    
    -- 🟦 C#
    vim.lsp.enable("omnisharp")
    
    -- 🔷 F#
    local home_dotnet_root = vim.fs.joinpath(vim.uv.os_homedir(), ".dotnet")
    local dotnet_root = nil
    if vim.fn.executable(vim.fs.joinpath(home_dotnet_root, "dotnet")) == 1 then
      dotnet_root = home_dotnet_root
    else
      local dotnet = vim.fn.exepath("dotnet")
      local resolved_dotnet = dotnet ~= "" and (vim.uv.fs_realpath(dotnet) or dotnet) or ""
      dotnet_root = resolved_dotnet ~= "" and vim.fs.dirname(resolved_dotnet) or nil
    end

    if dotnet_root then
      vim.lsp.config("fsautocomplete", {
        cmd_env = {
          DOTNET_ROOT = dotnet_root,
          PATH = dotnet_root .. ":" .. vim.env.PATH,
        },
      })
    end
    vim.lsp.enable("fsautocomplete")

    -- 🐹 Go
    vim.lsp.config("gopls", {
      settings = {
        gopls = {
          completeUnimported = true,
          gofumpt = true,
          staticcheck = true,
          usePlaceholders = true,
          analyses = {
            nilness = true,
            unusedparams = true,
            unusedwrite = true,
            useany = true,
          },
        },
      },
    })
    vim.lsp.enable("gopls")
    
    -- 🌙 Lua (Neovim configuration files)
    vim.lsp.config("lua_ls", {
      settings = {
        Lua = {
          diagnostics = {
            globals = { "vim" },  -- Recognize 'vim' as a global
          },
          completion = {
            callSnippet = "Replace",
          },
        },
      },
    })
    vim.lsp.enable("lua_ls")
  end,
}
