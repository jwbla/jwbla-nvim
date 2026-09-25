require("jwbla.remap")
require("jwbla.aliases")
require("jwbla.keystats").setup()
require("jwbla.set")
require("jwbla.lazy")
require("jwbla.treesitter")
require("jwbla.left").setup()   -- left-hand mirror; must come after all mappings exist

require 'colorizer'.setup()
local autocmd = vim.api.nvim_create_autocmd
vim.cmd.colorscheme "moonfly"
vim.opt.laststatus=3
vim.opt.foldmethod="indent"
vim.opt.foldlevel=99

autocmd('LspAttach', {
    callback = function(e)
        local map = vim.keymap.set
        local function o(desc) return { buffer = e.buf, silent = true, desc = desc } end

        map("n", "<leader>lj", vim.lsp.buf.definition,       o("Definition"))
        map("n", "<C-]>",      vim.lsp.buf.definition,       o("Definition"))
        map("n", "K",          vim.lsp.buf.hover,            o("Hover"))
        map("n", "<leader>lk", vim.lsp.buf.code_action,      o("Code action"))
        map("v", "<leader>lk", vim.lsp.buf.code_action,      o("Code action"))
        map("n", "<leader>ll", vim.lsp.buf.references,       o("References"))
        map("n", "<leader>l;", vim.lsp.buf.rename,           o("Rename"))
        map("n", "<leader>lh", vim.diagnostic.open_float,    o("Line diagnostics"))
        map("n", "<leader>ly", vim.lsp.buf.workspace_symbol, o("Workspace symbols"))
        map("n", "<leader>li", vim.lsp.buf.implementation,   o("Implementation"))
        map("n", "<leader>lu", vim.lsp.buf.type_definition,  o("Type definition"))
        map("n", "<leader>lp", vim.lsp.buf.declaration,      o("Declaration"))
        map("n", "<leader>lo", vim.lsp.buf.signature_help,   o("Signature / params"))
        map("n", "<leader>l=", function() vim.lsp.buf.format({ async = true }) end,
                                                             o("Format"))

        -- Signature help moved OFF insert <C-h>, which frees ctrl-backspace again.
        map("i", "<C-k>", vim.lsp.buf.signature_help, o("Signature help"))

        -- Direction fixed (these were inverted) + 0.11 API.
        map("n", "]d", function() vim.diagnostic.jump({ count =  1, float = true }) end,
                       o("Next diagnostic"))
        map("n", "[d", function() vim.diagnostic.jump({ count = -1, float = true }) end,
                       o("Prev diagnostic"))
    end
})

require('overseer').setup();

-- bind gltf to json
vim.filetype.add({
    extension = {
        gltf = "json"
    },
})

-- create word wrap macro
vim.api.nvim_create_user_command('WordWrap', function()
  if vim.wo.wrap and vim.wo.linebreak then
    vim.wo.wrap = false
    vim.wo.linebreak = false
    print("Word Wrap: off")
  else
    vim.wo.wrap = true
    vim.wo.linebreak = true
    print("Word Wrap: on")
  end
end, { bang = false, bar = true })
