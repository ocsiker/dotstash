local M = {}

-- Tìm các mục "=== `từ khoá`" trong mọi file .adoc dưới thư mục hiện tại
function M.search_adoc_keywords()
  local items = {}
  for _, file in ipairs(vim.fn.glob("**/*.adoc", true, true)) do
    for lnum, line in ipairs(vim.fn.readfile(file)) do
      local keyword = line:match("^=== `(.*)`%s*$")
      if keyword then
        items[#items + 1] = {
          text = keyword .. " " .. file,
          keyword = keyword,
          file = file,
          pos = { lnum, 0 },
        }
      end
    end
  end

  if #items == 0 then
    vim.notify("No keywords found in any AsciiDoc files", vim.log.levels.WARN)
    return
  end

  Snacks.picker.pick({
    title = "AsciiDoc Keywords",
    items = items,
    format = function(item)
      return {
        { item.keyword, "SnacksPickerLabel" },
        { "  " },
        { item.file, "SnacksPickerComment" },
      }
    end,
  })
end

return M
