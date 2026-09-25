return {
    'nvim-telescope/telescope.nvim',
    dependencies = {
        "nvim-lua/plenary.nvim",
        { 'nvim-telescope/telescope-fzf-native.nvim', build = 'cmake -S. -Bbuild -DCMAKE_BUILD_TYPE=Release && cmake --build build --config Release' }
    },
    config = function()
        require('telescope').setup({
            extensions = {
                fzf = {}
            }
        })
        local b = require("telescope.builtin")
        local map = vim.keymap.set
        local function grep_prompt()
            b.grep_string({ search = vim.fn.input("Grep Query: ") })
        end

        map("n", "<leader><leader>", b.find_files, { desc = "Find files" })  -- grandfathered
        map("n", "<C-p>",            b.git_files,  { desc = "Git files" })

        map("n", "<leader>pj", b.find_files, { desc = "Find files" })
        map("n", "<leader>pk", b.live_grep,  { desc = "Live grep" })
        map("n", "<leader>pl", b.buffers,    { desc = "Buffers" })
        map("n", "<leader>p;", b.git_files,  { desc = "Git files" })
        map("n", "<leader>ph", b.help_tags,  { desc = "Help tags" })
        map("n", "<leader>po", b.oldfiles,   { desc = "Recent files" })
        map("n", "<leader>pi", grep_prompt,  { desc = "Grep prompt" })
        map("n", "<leader>pu", b.keymaps,    { desc = "Keymaps (searchable cheatsheet)" })
        map("n", "<leader>pp", b.resume,     { desc = "Resume last picker" })
        map("n", "<leader>py", b.lsp_document_symbols,     { desc = "Document symbols" })
        map("n", "<leader>pn", b.diagnostics,              { desc = "Diagnostics" })
        map("n", "<leader>p.", b.current_buffer_fuzzy_find, { desc = "Fuzzy find in buffer" })
        map("n", "<leader>pm", b.marks,      { desc = "Marks" })

        map("n", "<leader>;h", b.git_commits,  { desc = "Commits (history)" })
        map("n", "<leader>;y", b.git_branches, { desc = "Branches" })
        map("n", "<leader>;/", b.git_status,   { desc = "Changed files" })
    end
}
