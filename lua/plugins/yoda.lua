-- Yoda: front end for the scratch repository (lua/yoda), set up from lua/config/keymaps.lua.
-- Only its which-key group lives here: it is configuration code, not a plugin to install.
return {
    {
        "folke/which-key.nvim",
        opts = {
            spec = {
                { "<leader>z", group = "Scratch", icon = { icon = "󰂺", color = "red" } },
            },
        },
    },
}
