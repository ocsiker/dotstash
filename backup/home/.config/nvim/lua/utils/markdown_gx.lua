local M = {}

-- ============================================================
-- Configuration
-- ============================================================

-- Đổi thành "vivaldi-snapshot" nếu bạn dùng Vivaldi Snapshot
M.browser = "vivaldi"

-- ============================================================
-- Utilities
-- ============================================================

local function notify(msg, level)
  vim.notify(msg, level or vim.log.levels.INFO, {
    title = "Markdown gx",
  })
end

local function trim(str)
  return str:gsub("^%s+", ""):gsub("%s+$", "")
end

-- Remove optional Markdown/Pandoc attributes:
--
-- ./image.jpg {width=300}
-- ./image.jpg{width=300}
--
local function clean_path(path)
  path = trim(path)

  -- Remove optional title:
  -- (image.jpg "title")
  path = path:gsub('%s+"[^"]*"$', "")
  path = path:gsub("%s+'[^']*'$", "")

  -- Remove Pandoc attributes
  path = path:gsub("%s*%b{}", "")

  return trim(path)
end

-- ============================================================
-- Extract target under cursor
-- ============================================================

local function get_markdown_target()
  local line = vim.api.nvim_get_current_line()
  local col = vim.api.nvim_win_get_cursor(0)[2] + 1

  -- ----------------------------------------------------------
  -- Markdown image:
  --
  -- ![alt](./image.jpg)
  -- ![alt](./image.jpg "title")
  -- ----------------------------------------------------------

  for start_pos, alt, target in line:gmatch("()!%[([^%]]*)%]%(([^)]*)%)") do
    local end_pos = start_pos + #alt + #target + 4

    if col >= start_pos and col <= end_pos then
      return clean_path(target)
    end
  end

  -- ----------------------------------------------------------
  -- Markdown link:
  --
  -- [text](./image.jpg)
  -- ----------------------------------------------------------

  for start_pos, text, target in line:gmatch("()%[([^%]]*)%]%(([^)]*)%)") do
    local end_pos = start_pos + #text + #target + 3

    if col >= start_pos and col <= end_pos then
      return clean_path(target)
    end
  end

  -- ----------------------------------------------------------
  -- HTML image:
  --
  -- <img src="./image.jpg">
  -- <img src='./image.jpg'>
  -- ----------------------------------------------------------

  for start_pos, target in line:gmatch('()<img%s+[^>]*src="([^"]+)"[^>]*>') do
    local end_pos = start_pos + #target + 20

    if col >= start_pos and col <= end_pos then
      return clean_path(target)
    end
  end

  for start_pos, target in line:gmatch("()<img%s+[^>]*src='([^']+)'[^>]*>") do
    local end_pos = start_pos + #target + 20

    if col >= start_pos and col <= end_pos then
      return clean_path(target)
    end
  end

  -- ----------------------------------------------------------
  -- If cursor is directly on a URL/path anywhere in the line
  -- ----------------------------------------------------------

  local candidates = {}

  for start_pos, target in line:gmatch("()(https?://[^%s<>)%]]+)") do
    table.insert(candidates, {
      start = start_pos,
      finish = start_pos + #target - 1,
      target = target,
    })
  end

  for start_pos, target in line:gmatch("()([%./~%w_%-]+%.%w+)") do
    table.insert(candidates, {
      start = start_pos,
      finish = start_pos + #target - 1,
      target = target,
    })
  end

  for _, item in ipairs(candidates) do
    if col >= item.start and col <= item.finish then
      return clean_path(item.target)
    end
  end

  return nil
end

-- ============================================================
-- Resolve local path
-- ============================================================

local function resolve_path(path)
  -- Remove surrounding <>
  path = path:gsub("^<", ""):gsub(">$", "")

  -- URL
  if path:match("^https?://") then
    return path
  end

  -- file:// URL
  if path:match("^file://") then
    return path
  end

  -- Expand ~
  if path:sub(1, 2) == "~/" then
    path = vim.fn.expand("~") .. path:sub(2)
  end

  -- Absolute path
  if path:sub(1, 1) == "/" then
    return vim.fn.fnamemodify(path, ":p")
  end

  -- Relative to current Markdown file
  local markdown_dir = vim.fn.expand("%:p:h")

  return vim.fn.fnamemodify(markdown_dir .. "/" .. path, ":p")
end

-- ============================================================
-- Open target
-- ============================================================

local function open_target(target)
  if not target then
    notify("Không tìm thấy link/ảnh tại vị trí con trỏ", vim.log.levels.WARN)
    return
  end

  -- ----------------------------------------------------------
  -- URL
  -- ----------------------------------------------------------

  if target:match("^https?://") then
    vim.fn.jobstart({
      M.browser,
      target,
    }, {
      detach = true,
    })

    notify("Opening URL: " .. target)
    return
  end

  -- ----------------------------------------------------------
  -- Local file
  -- ----------------------------------------------------------

  local path = resolve_path(target)

  if not vim.uv.fs_stat(path) then
    notify("File không tồn tại:\n" .. path, vim.log.levels.ERROR)
    return
  end

  -- Convert local path to file:// URL
  local uri = "file://" .. path

  vim.fn.jobstart({
    M.browser,
    uri,
  }, {
    detach = true,
  })

  notify("Opening: " .. path)
end

-- ============================================================
-- Public command
-- ============================================================

function M.open()
  local target = get_markdown_target()
  open_target(target)
end

return M
