-- Pre-port keys, each remapped onto its right-hand replacement.
-- STRICT = true  : old keys do nothing (forces the new habit).
-- STRICT = false : old keys still fire, and which-key labels them with the new key.
-- Flip this on a bad day rather than reverting. Spec: docs/right-hand-keymaps.md §9.
local STRICT = true

if STRICT then return end

local aliases = {
  -- mode  old               new
  { "n", "<leader>pf",  "<leader>pj" },
  { "n", "<leader>pg",  "<leader>pk" },
  { "n", "<leader>pb",  "<leader>pl" },
  { "n", "<leader>ps",  "<leader>pi" },
  { "n", "<leader>pt",  "<leader>p/" },
  { "n", "<leader>vh",  "<leader>ph" },
  { "n", "gd",          "<leader>lj" },
  { "n", "<leader>ca",  "<leader>lk" },
  { "v", "<leader>ca",  "<leader>lk" },
  { "n", "<leader>vrr", "<leader>ll" },
  { "n", "<leader>vrn", "<leader>l;" },
  { "n", "<leader>fr",  "<leader>l'" },
  { "n", "<leader>vd",  "<leader>lh" },
  { "n", "<leader>vws", "<leader>ly" },
  { "n", "<leader>tt",  "<leader>op" },
  { "n", "<leader>tT",  "<leader>oP" },
  { "n", "<leader>u",   "<leader>ou" },
  { "n", "<leader>cs",  "<leader>oy" },
  { "n", "<leader>cl",  "<leader>ol" },
  { "n", "<leader>xQ",  "<leader>ok" },
  { "n", "<leader>xL",  "<leader>on" },
  { "n", "<leader>/",   "<leader>o/" },
  { "n", "<leader>pv",  "<leader>oh" },
  { "n", "<leader>zm",  "<leader>o;" },
  { "n", "<leader>fu",  "<leader>o." },
  { "n", "<leader>gb",  "<leader>;k" },
  { "v", "<leader>r",   "<leader>mm" },
  { "n", "<leader>js",  "<leader>mj" },
  { "n", "<M-t>",       "<M-k>" },
  { "n", "<M-s>",       "<M-j>" },
  { "n", "<C-S-h>",     "\\H" },
  { "n", "<C-S-j>",     "\\J" },
  { "n", "<C-S-k>",     "\\K" },
  { "n", "<C-S-l>",     "\\L" },
  { "n", "<C-\\>",      "\\\\" },
  { "n", "<C-S-\\>",    "\\-" },
  { { "i", "s" }, "<Tab>",   "<C-l>" },
  { { "i", "s" }, "<S-Tab>", "<C-h>" },
}

for _, a in ipairs(aliases) do
  vim.keymap.set(a[1], a[2], a[3], { remap = true, desc = "-> " .. a[3] })
end
