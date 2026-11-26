-- Neovim Linting
-- stylua: ignore
--if true then return {} end

return {

    -- INFO: LazyVim default --

    -- 🩺 Code linting
    -- https://github.com/mfussenegger/nvim-lint
    {
        "mfussenegger/nvim-lint",
        enabled = true,
        opts = {
            events = { "BufWritePost", "BufReadPost", "InsertLeave" },
            linters_by_ft = {
                ["*"] = { "typos" },        -- Global: runs on all filetypes
            },
            -- Spell checker only on real files: not on the dashboard, pickers or scratch buffers
            linters = {
                typos = { condition = function(ctx) return ctx.filename ~= "" and vim.bo.buftype == "" end },
            },
        },
        -- No config: LazyVim's merges these overrides into nvim-lint's built-in linters (keeping their
        -- parsers), debounces linting and handles the "*" and "_" filetypes and `condition`.
    },

    -- INFO: LazyVim extra --

    -- TEST: External plugins --
}

-- vim: ts=4 sts=4 sw=4 et
