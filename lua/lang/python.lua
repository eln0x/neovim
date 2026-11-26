-- Neovim Python
-- stylua: ignore
--if true then return {} end

return {
    -- 🧩 Recommended conditional loading (only when needed)
    recommended = function()
        return LazyVim.extras.wants({
            ft = "python",
            root = {
                "pyproject.toml",
                "setup.py",
                "setup.cfg",
                "requirements.txt",
                "Pipfile",
                "pyrightconfig.json",
            },
        })
    end,
    -- 🌳 Treesitter: Syntax highlighting & parsing
    {
        "nvim-treesitter/nvim-treesitter",
        opts = { ensure_installed = { "python", "ninja", "rst", "toml", "jinja" } },
    },
    -- 🔧 Mason: Tool installation manager
    {
        "mason-org/mason.nvim",
        optional = true,
        opts = function(_, opts)
            local new = {
                "basedpyright",     -- language server protocol and type checker
                "ruff",             -- linter (language server), fixer and formatter
                "debugpy",          -- debugger
            }
            for _, tool in ipairs(new) do
                if not vim.tbl_contains(opts.ensure_installed, tool) then
                    table.insert(opts.ensure_installed, tool)
                end
            end
        end,
    },
    -- ✨ Conform: Formatting
    {
        "stevearc/conform.nvim",
        optional = true,
        opts = {
            formatters_by_ft = {
                -- conform built-ins: run from the project root (pyproject.toml, ruff.toml), and
                -- ruff_fix uses --exit-zero so unfixable errors do not abort formatting
                python = { "ruff_fix", "ruff_format" },
            },
            formatters = {},
        }
    },
    -- 🧠 LSP: Language server configuration
    {
        "neovim/nvim-lspconfig",
        optional = true,
        opts = {
            servers = {
                -- basedpyright (types) and ruff (lint) cover it all: no nvim-lint linter for python
                basedpyright = {
                    settings = {
                        basedpyright = {
                            disableOrganizeImports = true, -- let Ruff handle it
                            analysis = {
                                typeCheckingMode = "basic", -- 'off', 'basic', 'strict'
                                autoImportCompletions = true,
                                diagnosticMode = "workspace", -- analyze all files
                                useLibraryCodeForTypes = true,
                                autoSearchPaths = true,
                            },
                        },
                    },
                },
                ruff = {
                    cmd_env = { RUFF_TRACE = "messages" },
                    init_options = {
                        settings = {
                            logLevel = "error",
                        },
                    },
                    keys = {
                        {
                            "<leader>co",
                            LazyVim.lsp.action["source.organizeImports"],
                            desc = "Organize Imports",
                        },
                    },
                },
            },
        },
    },
    -- 🐞 DAP for Python
    {
        "mfussenegger/nvim-dap",
        dependencies = {
            "mfussenegger/nvim-dap-python",
            -- stylua: ignore
            keys = {
                { "<leader>dPt", function() require('dap-python').test_method() end, desc = "Debug Method", ft = "python" },
                { "<leader>dPc", function() require('dap-python').test_class() end, desc = "Debug Class", ft = "python" },
            },
            config = function()
                require("dap-python").setup("debugpy-adapter")
            end,
        },
    },
    -- 🌍 Icons for Python-related files
    {
        "nvim-mini/mini.icons",
        optional = true,
        opts = {
            filetype = {
                python = { glyph = "", hl = "MiniIconsYellow" },
                py = { glyph = "", hl = "MiniIconsYellow" },
            },
        },
    },
    -- 🐍 Virtual Environment Manager: venv-selector
    {
        "linux-cultist/venv-selector.nvim",
        cmd = "VenvSelect",
        opts = {
            options = {
                notify_user_on_venv_activation = true,
                auto_select_venv = true,
                name = {
                    "venv",
                    ".venv",
                    ".env",
                },
            },
        },
        --  Call config for Python files and load the cached venv automatically
        ft = "python",
        keys = {
            { "<leader>cv", "<cmd>:VenvSelect<cr>", desc = "Select VirtualEnv", ft = "python" }
        },
    },
}

-- vim: ts=4 sts=4 sw=4 et
