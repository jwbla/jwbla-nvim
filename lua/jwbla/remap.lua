-- Right-hand-first keymaps. Every binding below is typeable with the right hand alone.
-- Shape: <leader> -> prefix -> key. Prefixes: p pickers, l lsp, o open, ; git, m make.
-- Windows: <C-hjkl> focus (unchanged), \ + key for management, Alt for resize.
-- Old keys live in lua/jwbla/aliases.lua behind a STRICT flag.
-- Spec: docs/right-hand-keymaps.md

vim.g.mapleader      = " "
vim.g.maplocalleader = " "  -- must NOT stay "\": that is now the window leader
vim.opt.timeoutlen   = 400

local map = vim.keymap.set
local function o(desc) return { noremap = true, silent = true, desc = desc } end

-- ── Escape without the left hand ──────────────────────────────
-- <C-[> is natively Esc in every mode and needs no mapping.
map("i", "jk", "<Esc>",        o("Escape"))
map("t", "jk", "<C-\\><C-n>",  o("Escape terminal"))

-- ── Window navigation: one chord, the primary path ────────────
-- \hjkl does the same thing for when you'd rather not hold Ctrl.
for _, k in ipairs({ "h", "j", "k", "l" }) do
  map("n", "<C-" .. k .. ">",  "<C-w>" .. k,          o("Focus window " .. k))
  map("n", "\\" .. k,          "<C-w>" .. k,          o("Focus window " .. k))
  map("n", "\\" .. k:upper(),  "<C-w>" .. k:upper(),  o("Move window " .. k:upper()))
end

-- ── Window management: \ plus one key, unshifted ──────────────
map("n", "\\\\",   "<cmd>vsplit<CR>", o("Split vertical"))
map("n", "\\-",    "<cmd>split<CR>",  o("Split horizontal"))
map("n", "\\o",    "<C-w>o",          o("Only this window"))
map("n", "\\p",    "<C-w>p",          o("Previous window"))
map("n", "\\=",    "<C-w>=",          o("Equalize windows"))
map("n", "\\<BS>", "<C-w>c",          o("Close window"))

-- Resize stays on Alt: held modifiers repeat better than key sequences.
map("n", "<M-,>", "<C-w>5<", o("Window narrower"))
map("n", "<M-.>", "<C-w>5>", o("Window wider"))
map("n", "<M-k>", "<C-w>+",  o("Window taller"))
map("n", "<M-j>", "<C-w>-",  o("Window shorter"))

-- Visual: move selected lines
map("v", "<A-k>", ":move '<-2<CR>gv=gv", o("Move lines up"))
map("v", "<A-j>", ":move '>+1<CR>gv=gv", o("Move lines down"))

-- ── Insert-mode chords: snippet jumps + delete-word, resolved ─
-- (These used to live on <Tab>/<S-Tab> inside the nvim-cmp mapping table.)
local function ls_jump(dir)
  local ok, ls = pcall(require, "luasnip")
  if not ok then return false end
  local can = ls.locally_jumpable or ls.jumpable
  if can(dir) then ls.jump(dir) return true end
  return false
end

map({ "i", "s" }, "<C-l>", function() ls_jump(1) end, o("Snippet: next placeholder"))
map("s", "<C-h>", function() ls_jump(-1) end, o("Snippet: prev placeholder"))
map("i", "<C-h>", function()
  if not ls_jump(-1) then
    vim.api.nvim_feedkeys(vim.keycode("<C-w>"), "n", false)
  end
end, o("Snippet: prev placeholder, else delete word back"))

-- ── <leader>l' : regex rename, lives next to LSP rename ───────
-- Not silent: it deliberately leaves you in the cmdline.
map("n", "<leader>l'",
  [[:%s/\<<C-r><C-w>\>/<C-r><C-w>/gI<Left><Left><Left>]],
  { noremap = true, desc = "Substitute word under cursor" })

-- ── <leader>o : Open / toggle ─────────────────────────────────
map("n", "<leader>oh", vim.cmd.Ex,                      o("File explorer"))
map("n", "<leader>o/", "<cmd>HideComments<CR>",         o("Hide comments"))
map("n", "<leader>o,", "<cmd>WordWrap<CR>",             o("Word wrap"))
map("n", "<leader>o.", "<cmd>CellularAutomaton make_it_rain<CR>", o("Make it rain"))
map("n", "<leader>om", function() require("FTerm").toggle() end, o("Floating terminal"))

-- Option toggles. Each reports its new state so the effect is visible.
local function toggle(name, get, set)
  return function()
    local on = not get()
    set(on)
    vim.notify(name .. ": " .. (on and "on" or "off"))
  end
end
map("n", "<leader>oi", toggle("Inlay hints",
  function() return vim.lsp.inlay_hint.is_enabled({ bufnr = 0 }) end,
  function(on) vim.lsp.inlay_hint.enable(on, { bufnr = 0 }) end), o("Inlay hints"))
map("n", "<leader>oo", toggle("Diagnostics",
  function() return vim.diagnostic.is_enabled() end,
  function(on) vim.diagnostic.enable(on) end), o("Diagnostics"))
map("n", "<leader>o'", toggle("Whitespace",
  function() return vim.wo.list end,
  function(on) vim.wo.list = on end), o("Show whitespace"))
map("n", "<leader>o-", toggle("Colour column",
  function() return vim.wo.colorcolumn ~= "" end,
  function(on) vim.wo.colorcolumn = on and "100" or "" end), o("Colour column"))
map("n", "<leader>o=", toggle("Relative numbers",
  function() return vim.wo.relativenumber end,
  function(on) vim.wo.relativenumber = on end), o("Relative numbers"))
map("n", "<leader>o]", toggle("Spell",
  function() return vim.wo.spell end,
  function(on) vim.wo.spell = on end), o("Spell check"))

-- ── <leader>; : Git ───────────────────────────────────────────
map("n", "<leader>;j", "<cmd>Git<CR>",       o("Git status"))
map("n", "<leader>;k", "<cmd>Git blame<CR>", o("Git blame"))
map("n", "<leader>;l", "<cmd>Git diff<CR>",  o("Git diff"))

-- ── <leader>m : Make / run ────────────────────────────────────
function RunSelectionInFTerm()
  local start_line, start_col = vim.fn.getpos("'<")[2], vim.fn.getpos("'<")[3]
  local end_line, end_col = vim.fn.getpos("'>")[2], vim.fn.getpos("'>")[3]

  -- Get selected text
  local lines = vim.api.nvim_buf_get_lines(0, start_line - 1, end_line, false)
  if #lines == 0 then return end

  -- If only one line, respect start and end columns
  if #lines == 1 then
    lines[1] = string.sub(lines[1], start_col, end_col)
  end

  -- Join lines and trim whitespace
  local command = table.concat(lines, "\n"):gsub("^%s*(.-)%s*$", "%1")

  if command == "" then return end

  -- Run in FTerm
  require("FTerm").scratch({ cmd = command })
end

function JSReplFTerm()
  local filetype = vim.bo.filetype
  local filename = vim.fn.expand("%:p") -- Get full path of the current file

  if filetype == "javascript" and vim.fn.filereadable(filename) == 1 then
    -- If inside a .js file, run the file
    require("FTerm").scratch({ cmd = "node " .. vim.fn.shellescape(filename) })
  else
    -- Otherwise, open the Node.js REPL
    require("FTerm").scratch({ cmd = "node" })
  end
end

map("v", "<leader>mm", ":lua RunSelectionInFTerm()<CR>", o("Run selection"))
map("n", "<leader>mj", ":lua JSReplFTerm()<CR>",         o("JS repl / run file"))
map("n", "<leader>mo", "<cmd>OverseerToggle<CR>",        o("Overseer toggle"))
map("n", "<leader>mk", "<cmd>OverseerRun<CR>",           o("Overseer run task"))
map("n", "<leader>ml", function()
  local overseer = require("overseer")
  local tasks = overseer.list_tasks({ recent_first = true })
  if vim.tbl_isempty(tasks) then
    vim.notify("No overseer task to restart", vim.log.levels.WARN)
  else
    overseer.run_action(tasks[1], "restart")
  end
end, o("Overseer restart last"))

-- vim-tbone: send text to the previously active tmux pane. Only useful inside tmux.
map("n", "<leader>m;", ":Twrite {last}<CR>", o("Send line to tmux pane"))
map("v", "<leader>m;", ":Twrite {last}<CR>", o("Send selection to tmux pane"))

-- ── Terminal toggle ───────────────────────────────────────────
function ToggleTerminal()
  for _, win in ipairs(vim.api.nvim_list_wins()) do
    if vim.bo[vim.api.nvim_win_get_buf(win)].buftype == "terminal" then
      vim.api.nvim_win_close(win, true)
      return
    end
  end
  vim.cmd("belowright split | terminal")
  vim.cmd("startinsert")
end
map("n", "<C-n>",      ToggleTerminal, o("Toggle bottom terminal"))
map("n", "<leader>oj", ToggleTerminal, o("Toggle bottom terminal"))
