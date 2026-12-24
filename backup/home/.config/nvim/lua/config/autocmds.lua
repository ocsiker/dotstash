-- Tự nạp ở sự kiện VeryLazy. Autocmd có sẵn của LazyVim:
-- https://github.com/LazyVim/LazyVim/blob/main/lua/lazyvim/config/autocmds.lua
-- Thiết lập riêng cho từng loại file nằm trong after/ftplugin/<filetype>.lua

-- Lưu fold và vị trí con trỏ khi rời file, nạp lại khi mở
local function has_view(buf)
  return buf == vim.api.nvim_get_current_buf()
    and vim.bo[buf].buftype == ""
    and vim.bo[buf].buflisted
    and vim.api.nvim_buf_get_name(buf) ~= ""
    and not vim.wo.diff
end

local group = vim.api.nvim_create_augroup("user_view", { clear = true })

for event, cmd in pairs({ BufWinLeave = "mkview!", BufWinEnter = "loadview" }) do
  vim.api.nvim_create_autocmd(event, {
    group = group,
    callback = function(ev)
      if has_view(ev.buf) then
        vim.cmd("silent! " .. cmd)
      end
    end,
  })
end
