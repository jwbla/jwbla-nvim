require('nvim-treesitter').setup({
    install_dir = vim.fn.stdpath('data') .. '/site'
})

require('nvim-treesitter').install({
    "bash",
    "c",
    "cpp",
    "java",
    "javascript",
    "json",
    "lua",
    "markdown",
    "markdown_inline",
    "python",
    "query",
    "regex",
    "rust",
    "sql",
    "typescript",
    "vim",
    "vimdoc",
    "yaml",
    "zsh",
})

require('nvim-treesitter-textobjects').setup({
    select = { lookahead = true },
    move = { set_jumps = true },
})


-- Autocommands
vim.api.nvim_create_autocmd("FileType", {
    pattern = {
        "bash",
        "c",
        "cpp",
        "java",
        "javascript",
        "json",
        "lua",
        "markdown",
        "markdown_inline",
        "python",
        "query",
        "regex",
        "rust",
        "sql",
        "typescript",
        "vim",
        "vimdoc",
        "yaml",
        "zsh",
    },
    callback = function(ev)
        vim.treesitter.start()

        -- Incremental selection (lua/jwbla/incsel.lua). Buffer-local so <CR> keeps its
        -- meaning in quickfix, netrw, fugitive and friends.
        local incsel = require("jwbla.incsel")
        local o = { buffer = ev.buf, silent = true }
        vim.keymap.set("n", "<CR>", incsel.start,  vim.tbl_extend("force", o, { desc = "Select node" }))
        vim.keymap.set("x", "<CR>", incsel.grow,   vim.tbl_extend("force", o, { desc = "Grow selection" }))
        vim.keymap.set("x", "<BS>", incsel.shrink, vim.tbl_extend("force", o, { desc = "Shrink selection" }))
    end,
})

-- ── Text objects ────────────────────────────────────────────────
-- The main branch binds nothing by default. i/a are the operator prefixes; the tail
-- key is assigned by frequency onto the right hand (see docs/right-hand-keymaps.md §12).
local sel  = require("nvim-treesitter-textobjects.select")
local mv   = require("nvim-treesitter-textobjects.move")
local swap = require("nvim-treesitter-textobjects.swap")
local map  = vim.keymap.set

for _, ob in ipairs({
    { "j", "function" },
    { "k", "class" },
    { "l", "parameter" },
    { "o", "block" },
    { "h", "conditional" },
    { "u", "loop" },
    { ";", "call" },
}) do
    local key, cap = ob[1], ob[2]
    map({ "x", "o" }, "a" .. key, function() sel.select_textobject("@" .. cap .. ".outer", "textobjects") end,
        { desc = "around " .. cap })
    map({ "x", "o" }, "i" .. key, function() sel.select_textobject("@" .. cap .. ".inner", "textobjects") end,
        { desc = "inner " .. cap })
end

for _, m in ipairs({
    { "]m", "goto_next_start",     "@function.outer", "Next function" },
    { "[m", "goto_previous_start", "@function.outer", "Prev function" },
    { "]]", "goto_next_start",     "@class.outer",    "Next class" },
    { "[[", "goto_previous_start", "@class.outer",    "Prev class" },
}) do
    map({ "n", "x", "o" }, m[1], function() mv[m[2]](m[3], "textobjects") end, { desc = m[4] })
end

-- Swap parameters. , and . mirror the <M-,>/<M-.> left/right sense.
map("n", "<leader>l.", function() swap.swap_next("@parameter.inner") end,     { desc = "Swap param right" })
map("n", "<leader>l,", function() swap.swap_previous("@parameter.inner") end, { desc = "Swap param left" })
