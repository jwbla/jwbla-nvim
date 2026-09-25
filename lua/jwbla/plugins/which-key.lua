return {
    "folke/which-key.nvim",
    event = "VeryLazy",
    opts = {
        preset = "modern",
        delay = 300,
        -- Only the active side (see :LeftHand in lua/jwbla/left.lua) is shown, so the
        -- popup lists one set of groups with full sub-popups. Both sides stay mapped.
        filter = function(m)
            local left = require("jwbla.left")
            local side = left.side(m.lhs)
            return side == nil or side == left.active_side()
        end,
        spec = {
            { "<leader>p", group = "pickers" },
            { "<leader>l", group = "lsp" },
            { "<leader>o", group = "open / toggle" },
            { "<leader>;", group = "git" },
            { "<leader>m", group = "make / run" },
            -- left-hand mirrors
            { "<leader>q", group = "pickers" },
            { "<leader>s", group = "lsp" },
            { "<leader>w", group = "open / toggle" },
            { "<leader>a", group = "git" },
            { "<leader>v", group = "make / run" },
            { "\\", group = "window" },
            { "]", group = "next" },
            { "[", group = "prev" },
        },
    },
    keys = {
        {
            "<leader>?",
            function()
                -- loop = true keeps the popup open after each keypress so the
                -- whole <leader> tree can be browsed. <Esc> closes it.
                require("which-key").show({ keys = "<leader>", loop = true })
            end,
            desc = "Leader cheatsheet",
        },
    },
}
