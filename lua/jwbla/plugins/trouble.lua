return {
  "folke/trouble.nvim",
  opts = {}, -- for default options, refer to the configuration section for custom setup.
  cmd = "Trouble",
  keys = {
    { "<leader>op", "<cmd>Trouble diagnostics toggle<cr>",                        desc = "Problems" },
    { "<leader>oP", "<cmd>Trouble diagnostics toggle filter.buf=0<cr>",           desc = "Problems (buffer)" },
    { "<leader>oy", "<cmd>Trouble symbols toggle focus=false<cr>",                desc = "Symbols" },
    { "<leader>ol", "<cmd>Trouble lsp toggle focus=false win.position=right<cr>", desc = "LSP refs" },
    { "<leader>ok", "<cmd>Trouble qflist toggle<cr>",                             desc = "Quickfix" },
    { "<leader>on", "<cmd>Trouble loclist toggle<cr>",                            desc = "Location list" },
  },
}
