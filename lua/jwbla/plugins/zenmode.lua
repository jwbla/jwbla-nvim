return {
    'folke/zen-mode.nvim',
    opts = {
        cmd = "ZenMode",
    },
    config = function()
        vim.keymap.set('n', '<leader>o;', function()
            require('zen-mode').toggle()
        end, { desc = "Zen mode" })
    end
}
