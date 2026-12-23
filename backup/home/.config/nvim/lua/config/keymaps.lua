-- Keymaps are automatically loaded on the VeryLazy event
-- Default keymaps that are always set: https://github.com/LazyVim/LazyVim/blob/main/lua/lazyvim/config/keymaps.lua
-- Add any additional keymaps here
--
vim.keymap.set("n", "g/", function()
  local dir = vim.fn.expand("%:p:h") -- Lấy đường dẫn thư mục của file hiện tại (an toàn hơn %:p:h trong cmd)
  if dir == "" then
    vim.notify("No file open, cannot change directory.", vim.log.levels.WARN)
    return
  end
  vim.cmd("lcd " .. vim.fn.fnameescape(dir)) -- Chạy lcd, escape path nếu cần (an toàn với ký tự đặc biệt)
  vim.notify("Changed to directory: " .. dir, vim.log.levels.INFO) -- Hiển thị thông báo
end, { desc = "change to dir of current file" })

vim.keymap.set("n", "<leader>fk", function()
  require("adoc_search").search_adoc_keywords()
end, { desc = "Search AsciiDoc keywords" })

local keymaps = {
  "config.keymaps.asciidoc",
}

for _, mod in ipairs(keymaps) do
  local ok, err = pcall(require, mod)
  if not ok then
    vim.notify("Lỗi khi load keymap: " .. mod .. "\n" .. err, vim.log.levels.ERROR)
  end
end

-- Mở file hiện tại trên GitHub
vim.keymap.set("n", "<leader>go", function()
  Snacks.gitbrowse()
end, { desc = "Open on GitHub" })

-- <leader>cd là "Line Diagnostics" của LazyVim nên dùng <leader>fd
vim.keymap.set("n", "<leader>fd", function()
  local current_file = vim.api.nvim_buf_get_name(0)
  if current_file == "" then
    print("Buffer hiện tại không có file!")
    return
  end

  local real_path = vim.uv.fs_realpath(current_file)
  if not real_path then
    print("Không thể tìm thấy đường dẫn thật!")
    return
  end

  -- Lấy thư mục chứa file thật
  local dir = vim.fn.fnamemodify(real_path, ":h")

  -- Chuyển thư mục gốc của Neovim
  vim.cmd("cd " .. vim.fn.fnameescape(dir))

  -- Nếu file đang mở là symlink, đổi tên buffer sang đường dẫn thật và tải lại
  if real_path ~= current_file then
    vim.api.nvim_buf_set_name(0, real_path)
    vim.cmd("silent! edit!") -- Tải lại file từ đường dẫn mới một cách an toàn
  end

  print("Đã chuyển đến và cập nhật buffer tại: " .. dir)
end, { desc = "CD và tải lại file theo đường dẫn thật" })

-- gán phím cho jdtls wipedata and restart
vim.api.nvim_create_autocmd("FileType", {
  pattern = "java",
  callback = function(event)
    vim.keymap.set("n", "<leader>cJ", "<cmd>JdtWipeDataAndRestart<cr>", {
      buffer = event.buf,
      desc = "JDTLS Wipe Data & Restart",
    })
  end,
})
