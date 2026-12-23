-- Đọc khoá API từ biến môi trường, nếu không có thì từ file nằm NGOÀI dotfiles:
--   ~/.local/share/nvim/keys.json   ví dụ: { "GROQ_API_KEY": "..." }
local M = {}

M.path = vim.fn.stdpath("data") .. "/keys.json"

local cache

---@param name string
---@return string key "" nếu chưa cấu hình
function M.get(name)
  local env = vim.env[name]
  if env and env ~= "" then
    return env
  end
  if not cache then
    cache = {}
    local f = io.open(M.path, "r")
    if f then
      local ok, data = pcall(vim.json.decode, f:read("*a"))
      f:close()
      if ok and type(data) == "table" then
        cache = data
      else
        vim.notify("File khoá không phải JSON hợp lệ: " .. M.path, vim.log.levels.ERROR)
      end
    end
  end
  return cache[name] or ""
end

return M
