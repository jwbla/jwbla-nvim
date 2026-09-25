-- Incremental selection by walking the treesitter node ancestry.
-- The main branch of nvim-treesitter dropped the module, so this is the ~60 line version.
--   <CR> in normal  : select the node under the cursor
--   <CR> in visual  : grow to the parent node (or to the node enclosing a hand-made selection)
--   <BS> in visual  : shrink back one step
local M = {}
local stacks = {} -- bufnr -> { TSNode, ... }

-- Node range as (1-based row, 0-based col), inclusive at both ends, to match visual marks.
local function bounds(node)
  local sr, sc, er, ec = node:range()
  if ec == 0 and er > sr then
    er = er - 1
    ec = #(vim.api.nvim_buf_get_lines(0, er, er + 1, false)[1] or "")
  end
  return sr + 1, sc, er + 1, math.max(ec - 1, 0)
end

local function visual_bounds()
  local v, c = vim.fn.getpos("v"), vim.fn.getpos(".")
  local sl, sc, el, ec = v[2], v[3] - 1, c[2], c[3] - 1
  if sl > el or (sl == el and sc > ec) then sl, sc, el, ec = el, ec, sl, sc end
  return sl, sc, el, ec
end

local function same(node, sl, sc, el, ec)
  local a, b, c, d = bounds(node)
  return a == sl and b == sc and c == el and d == ec
end

local function contains(node, sl, sc, el, ec)
  local a, b, c, d = bounds(node)
  return (a < sl or (a == sl and b <= sc)) and (c > el or (c == el and d >= ec))
end

local function select(node)
  local sl, sc, el, ec = bounds(node)
  if vim.fn.mode():match("^[vV\22]") then vim.cmd("normal! \27") end
  vim.api.nvim_win_set_cursor(0, { sl, sc })
  vim.cmd("normal! v")
  vim.api.nvim_win_set_cursor(0, { el, ec })
end

local function node_at(row, col)
  if not pcall(function() vim.treesitter.get_parser():parse() end) then return nil end
  return vim.treesitter.get_node({ pos = { row, col } })
end

function M.start()
  local cur = vim.api.nvim_win_get_cursor(0)
  local node = node_at(cur[1] - 1, cur[2])
  if not node then return end
  stacks[vim.api.nvim_get_current_buf()] = { node }
  select(node)
end

function M.grow()
  local buf = vim.api.nvim_get_current_buf()
  local sl, sc, el, ec = visual_bounds()
  local stack = stacks[buf]
  local node
  if stack and #stack > 0 and same(stack[#stack], sl, sc, el, ec) then
    node = stack[#stack]:parent()
  else
    -- Selection was made by hand (or is stale): find the smallest node enclosing it.
    node = node_at(sl - 1, sc)
    while node and not contains(node, sl, sc, el, ec) do node = node:parent() end
    stack = {}
    stacks[buf] = stack
  end
  while node and same(node, sl, sc, el, ec) do node = node:parent() end
  if not node then return end
  stack[#stack + 1] = node
  select(node)
end

function M.shrink()
  local stack = stacks[vim.api.nvim_get_current_buf()]
  if not stack or #stack <= 1 then return end
  table.remove(stack)
  select(stack[#stack])
end

return M
