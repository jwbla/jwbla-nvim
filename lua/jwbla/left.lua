-- Left-hand mirror of the <leader> namespaces.
--
-- Space is the left thumb on the Moonlander, so <leader> + right-hand key is a two-hand
-- chord. This mirrors every <leader> mapping across the keyboard so the same command is
-- reachable with the left hand alone, in the same group, at the same finger position:
--
--   right   p o i u y    h j k l ;    n m , . /    6 7 8 9 0
--   left    q w e r t    g f d s a    b v c x z    5 4 3 2 1
--
--   <leader>pj  find files   ->  <leader>qf
--   <leader>lk  code action  ->  <leader>sd
--   <leader>mm  run selection->  <leader>vv
--
-- Mirrors are generated from the live mappings, so they never drift from the right-hand
-- set. Keys with no left-hand twin (' - = [ ] \) are skipped.

local M = {}

local MIRROR = {}
for pair in ("pq ow ie ur yt hg jf kd ls ;a nb mv ,c .x /z 65 74 83 92 01"):gmatch("%S+") do
  local r, l = pair:sub(1, 1), pair:sub(2, 2)
  MIRROR[r] = l
  if r:upper() ~= r then MIRROR[r:upper()] = l:upper() end
end

local LEADER = vim.api.nvim_replace_termcodes("<leader>", true, true, true)
local RIGHT = {}
for r in pairs(MIRROR) do RIGHT[r] = true end
local LEFT = {}
for _, l in pairs(MIRROR) do LEFT[l] = true end

-- "L" / "R" for a <leader> mapping on one side of the keyboard, nil for anything else
-- (<leader><leader>, <leader>?, non-leader keys). Accepts raw or <leader>/<Space> notation.
function M.side(lhs)
  local tail = lhs:match("^" .. vim.pesc(LEADER) .. "(.+)$")
    or lhs:match("^<[Ll]eader>(.+)$") or lhs:match("^<[Ss]pace>(.+)$")
  if not tail then return nil end
  local first = tail:sub(1, 1)
  if LEFT[first] then return "L" elseif RIGHT[first] then return "R" end
  return nil
end

-- ── :LeftHand ─────────────────────────────────────────────────
-- Both sides are always mapped. The toggle chooses which side which-key shows, so the
-- popup lists one set of groups with full sub-popups. Persisted across sessions.
local STATE = vim.fs.joinpath(vim.fn.stdpath("state"), "lefthand")

function M.active_side()
  return vim.g.lefthand and "L" or "R"
end

function M.set(on)
  vim.g.lefthand = on
  pcall(function() require("which-key.buf").clear() end)
  vim.fn.mkdir(vim.fn.fnamemodify(STATE, ":h"), "p")
  if on then pcall(vim.fn.writefile, { "1" }, STATE) else pcall(vim.fn.delete, STATE) end
  vim.notify("Left-hand mode: " .. (on and "on" or "off"))
end


-- Returns the mirrored lhs, or nil when any key after <leader> has no twin.
local function mirror(lhs)
  if lhs:sub(1, #LEADER) ~= LEADER then return nil end
  local tail = lhs:sub(#LEADER + 1)
  if tail == "" or tail == LEADER or tail:find("<", 1, true) then return nil end
  local out = {}
  for i = 1, #tail do
    local m = MIRROR[tail:sub(i, i)]
    if not m then return nil end
    out[#out + 1] = m
  end
  return LEADER .. table.concat(out)
end

local function mirror_maps(maps, bufnr)
  for _, m in ipairs(maps) do
    local lhs = mirror(m.lhs)
    if lhs and m.desc and m.desc ~= "" then
      pcall(vim.keymap.set, m.mode, lhs, m.lhs, {
        remap = true, silent = true, buffer = bufnr, desc = m.desc,
      })
    end
  end
end

function M.setup()
  vim.g.lefthand = vim.fn.filereadable(STATE) == 1
  vim.api.nvim_create_user_command("LeftHand", function(c)
    if c.args == "on" then M.set(true)
    elseif c.args == "off" then M.set(false)
    else M.set(not vim.g.lefthand) end
  end, { nargs = "?", complete = function() return { "on", "off" } end, desc = "Toggle left-hand keymap display" })

  for _, mode in ipairs({ "n", "x", "o" }) do
    mirror_maps(vim.api.nvim_get_keymap(mode))
  end
  -- Buffer-local LSP maps are created on attach; mirror them once that has run.
  vim.api.nvim_create_autocmd("LspAttach", {
    group = vim.api.nvim_create_augroup("jwbla.left", { clear = true }),
    callback = function(e)
      vim.schedule(function()
        if not vim.api.nvim_buf_is_valid(e.buf) then return end
        for _, mode in ipairs({ "n", "x", "o" }) do
          mirror_maps(vim.api.nvim_buf_get_keymap(e.buf, mode), e.buf)
        end
      end)
    end,
  })
end

return M
