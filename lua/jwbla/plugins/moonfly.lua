return {
    "bluz71/vim-moonfly-colors",
    name = "moonfly",
    priority = 1000,
    init = function()
        -- Options must be set before the colorscheme loads. See :help moonfly.
        vim.g.moonflyCursorColor = true   -- cursor in the theme's blue
        vim.g.moonflyItalics = true       -- italic comments
        vim.g.moonflyNormalFloat = true   -- floats on the dark ground with a border
        vim.g.moonflyUnderlineMatchParen = true
    end,
}
