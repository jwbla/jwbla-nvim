-- Keystroke statistics for mappings, so re-tiering the keymap can be data-backed.
--
-- Listens with vim.on_key (typed keys only, never keys produced by a mapping), matches
-- the typed sequence against every mapping that has a `desc`, and counts each hit.
-- Nothing about the mappings themselves is touched, so this cannot break a binding.
--
--   :KeyStats          report in a float, sorted by count
--   :KeyStats csv      same rows as CSV in a scratch buffer
--   :KeyStats reset    zero the counters (asks first)
--
-- Data: stdpath("state")/keystats.json — per machine, outside the repo.

local M = {}

local PATH = vim.fs.joinpath(vim.fn.stdpath("state"), "keystats.json")
local MODES = { "n", "x", "o", "i", "t", "s" }

local data = { since = os.date("%Y-%m-%d"), counts = {} }
local index = {}          -- mode -> { exact = {raw -> desc}, prefix = {raw -> true} }
local buf, buf_mode, pending, last_t = "", nil, nil, 0
local dirty = false

-- ── Persistence ─────────────────────────────────────────────────
local function load()
  local ok, lines = pcall(vim.fn.readfile, PATH)
  if not ok or #lines == 0 then return end
  local ok2, decoded = pcall(vim.json.decode, table.concat(lines, "\n"))
  if ok2 and type(decoded) == "table" and type(decoded.counts) == "table" then
    data = decoded
  end
end

function M.counts() return data.counts end

function M.save()
  if not dirty then return end
  vim.fn.mkdir(vim.fn.fnamemodify(PATH, ":h"), "p")
  local ok, err = pcall(vim.fn.writefile, { vim.json.encode(data) }, PATH)
  if not ok then return vim.notify("KeyStats: could not write " .. PATH .. ": " .. tostring(err), vim.log.levels.WARN) end
  dirty = false
end

-- ── Mapping index ───────────────────────────────────────────────
-- Mapping lhs and typed keys are compared in keytrans() notation ("<Space>pj", "<C-L>"),
-- because a terminal can deliver a Ctrl chord in a different byte encoding than the
-- mapping table stores, and keytrans() normalises both to the same string.
-- A few Ctrl chords share a byte with a named key (<C-j> is newline, <C-i> is tab), and
-- keytrans() names them differently depending on which encoding they arrived in.
local CANON = {
  ["<C-J>"] = "<NL>", ["<C-I>"] = "<Tab>", ["<C-M>"] = "<CR>",
  ["<C-[>"] = "<Esc>", ["<C-H>"] = "<BS>", ["<C-@>"] = "<Nul>",
}
local function canon(s)
  return (s:gsub("<[^<>]+>", function(tok) return CANON[tok] or tok end))
end
local function norm(lhs)
  return canon(vim.fn.keytrans(vim.api.nvim_replace_termcodes(lhs, true, true, true)))
end

local function add(idx, m)
  if not m.desc or m.desc == "" then return end
  local key = norm(m.lhs)
  idx.exact[key] = m.desc
  for i = 1, #key - 1 do idx.prefix[key:sub(1, i)] = true end
end

local function rebuild()
  local bufnr = vim.api.nvim_get_current_buf()
  for _, mode in ipairs(MODES) do
    local idx = { exact = {}, prefix = {} }
    for _, m in ipairs(vim.api.nvim_get_keymap(mode)) do add(idx, m) end
    if vim.api.nvim_buf_is_valid(bufnr) then
      for _, m in ipairs(vim.api.nvim_buf_get_keymap(bufnr, mode)) do add(idx, m) end
    end
    index[mode] = idx
  end
end

-- ── Matching ────────────────────────────────────────────────────
local function mode_key()
  local m = vim.api.nvim_get_mode().mode
  local c = m:sub(1, 1)
  if c == "n" then return m:sub(2, 2) == "o" and "o" or "n" end
  if c == "v" or c == "V" or c == "\22" then return "x" end
  if c == "s" or c == "S" or c == "\19" then return "s" end
  if c == "i" then return "i" end
  if c == "t" then return "t" end
  return nil
end

local function bump(mode, lhs)
  local key = mode .. " " .. lhs
  data.counts[key] = (data.counts[key] or 0) + 1
  dirty = true
end

local function reset()
  buf, pending = "", nil
end

local function feed(mode, key)
  local idx = index[mode]
  if not idx then return reset() end
  buf = buf .. key
  local exact, prefix = idx.exact[buf], idx.prefix[buf]
  if exact and not prefix then
    bump(mode, buf); reset()
  elseif exact then
    pending = buf                       -- complete, but a longer mapping is still possible
  elseif not prefix then
    if pending then bump(mode, pending) end
    local retry = buf ~= key and (idx.exact[key] or idx.prefix[key])
    reset()
    if retry then feed(mode, key) end   -- this key may start a fresh sequence
  end
end

local function on_key(_, typed)
  if typed == nil or typed == "" then return end
  local mode = mode_key()
  if not mode then return reset() end
  local now = vim.uv.now()
  if mode ~= buf_mode or now - last_t > vim.o.timeoutlen then
    if pending and mode == buf_mode then bump(buf_mode, pending) end
    reset()
  end
  buf_mode, last_t = mode, now
  feed(mode, canon(vim.fn.keytrans(typed)))
end

-- ── Report ──────────────────────────────────────────────────────
local TIER = {}
for c in ("jkl;hfdsag"):gmatch(".") do TIER[c] = 1 end
for c in ("uiopyrewqt"):gmatch(".") do TIER[c] = 2 end
for c in ("mn,./vcxzb"):gmatch(".") do TIER[c] = 3 end
local LEFT = {}
for c in ("qwertasdfgzxcvb12345"):gmatch(".") do LEFT[c] = true end
local RIGHT = {}
for c in ("yuiophjkl;nm,./[]\\-='67890"):gmatch(".") do RIGHT[c] = true end

-- Split a keytrans() string into tokens: "<Space>pj" -> {"<Space>", "p", "j"}
local function tokens(s)
  local out, i = {}, 1
  while i <= #s do
    if s:sub(i, i) == "<" then
      local j = s:find(">", i, true)
      if j then out[#out + 1] = s:sub(i, j); i = j + 1 else out[#out + 1] = "<"; i = i + 1 end
    else
      out[#out + 1] = s:sub(i, i); i = i + 1
    end
  end
  return out
end

local function classify(lhs)
  local tier, hands = 0, {}
  for _, t in ipairs(tokens(lhs)) do
    local c = t
    if t == "<Space>" or t == "<CR>" or t == "<BS>" or t == "<Tab>" then
      c = nil                                     -- thumb keys, not tiered
    elseif #t > 1 then
      c = t:match("^<[CMAS]%-(.)>$")              -- <C-h>, <M-,> -> the letter
      if c then c = c:lower() end
    end
    if c then
      local ct = TIER[c] or 4
      if ct > tier then tier = ct end
      if LEFT[c] then hands.L = true elseif RIGHT[c] then hands.R = true end
      if c:match("%u") then tier = math.max(tier, 4) end -- shifted letters
    end
  end
  local hand = (hands.L and hands.R) and "LR" or (hands.L and "L" or (hands.R and "R" or "-"))
  return tier == 0 and "-" or tostring(tier), hand
end

local function rows()
  rebuild()
  local total, list = 0, {}
  for k, n in pairs(data.counts) do
    local mode, lhs = k:match("^(%S+) (.*)$")
    local desc = index[mode] and index[mode].exact[lhs] or "(no longer mapped)"
    local tier, hand = classify(lhs)
    list[#list + 1] = { n = n, mode = mode, lhs = lhs, desc = desc, tier = tier, hand = hand }
    total = total + n
  end
  table.sort(list, function(a, b) return a.n > b.n end)
  return list, total
end

local function show(lines, ft)
  local b = vim.api.nvim_create_buf(false, true)
  vim.api.nvim_buf_set_lines(b, 0, -1, false, lines)
  vim.bo[b].bufhidden, vim.bo[b].filetype, vim.bo[b].modifiable = "wipe", ft, false
  local width, height = 0, math.min(#lines, vim.o.lines - 4)
  for _, l in ipairs(lines) do width = math.max(width, vim.fn.strdisplaywidth(l)) end
  width = math.min(width + 2, vim.o.columns - 4)
  vim.api.nvim_open_win(b, true, {
    relative = "editor", width = width, height = height,
    row = math.floor((vim.o.lines - height) / 2), col = math.floor((vim.o.columns - width) / 2),
    style = "minimal", border = "rounded", title = " KeyStats since " .. data.since .. " ",
  })
  vim.keymap.set("n", "q", "<cmd>close<CR>", { buffer = b, nowait = true })
end

function M.report(arg)
  if arg == "reset" then
    if vim.fn.confirm("Zero all keystroke counts?", "&Yes\n&No", 2) == 1 then
      data = { since = os.date("%Y-%m-%d"), counts = {} }
      dirty = true; M.save()
      vim.notify("KeyStats reset")
    end
    return
  end
  local list, total = rows()
  if total == 0 then return vim.notify("KeyStats: nothing recorded yet") end
  local lines = {}
  if arg == "csv" then
    lines[1] = "count,share,mode,key,tier,hand,desc"
    for _, r in ipairs(list) do
      lines[#lines + 1] = string.format('%d,%.1f,%s,"%s",%s,%s,"%s"',
        r.n, 100 * r.n / total, r.mode, r.lhs:gsub('"', '""'), r.tier, r.hand, r.desc:gsub('"', '""'))
    end
    return show(lines, "csv")
  end
  lines[1] = string.format("%6s %6s  %-4s %-14s %-4s %-4s %s", "count", "share", "mode", "key", "tier", "hand", "action")
  lines[2] = string.rep("─", 70)
  for _, r in ipairs(list) do
    lines[#lines + 1] = string.format("%6d %5.1f%%  %-4s %-14s %-4s %-4s %s",
      r.n, 100 * r.n / total, r.mode, r.lhs, r.tier, r.hand, r.desc)
  end
  lines[#lines + 1] = ""
  lines[#lines + 1] = string.format("%d presses across %d mappings. tier: 1 home, 2 top, 3 bottom, 4 reach/shifted. q closes.", total, #list)
  show(lines, "keystats")
end

-- ── Setup ───────────────────────────────────────────────────────
function M.setup()
  load()
  local ns = vim.api.nvim_create_namespace("jwbla.keystats")
  vim.on_key(on_key, ns)

  local group = vim.api.nvim_create_augroup("jwbla.keystats", { clear = true })
  vim.api.nvim_create_autocmd({ "VimEnter", "BufEnter" }, { group = group, callback = rebuild })
  vim.api.nvim_create_autocmd("LspAttach", { group = group, callback = function() vim.schedule(rebuild) end })
  vim.api.nvim_create_autocmd("VimLeavePre", { group = group, callback = M.save })
  local timer = vim.uv.new_timer()
  timer:start(5 * 60 * 1000, 5 * 60 * 1000, vim.schedule_wrap(M.save))
  rebuild()

  vim.api.nvim_create_user_command("KeyStats", function(c) M.report(c.args) end, {
    nargs = "?", complete = function() return { "csv", "reset" } end,
    desc = "Mapping usage report",
  })
end

return M
