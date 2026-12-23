-- Autocmds are automatically loaded on the VeryLazy event
-- Default autocmds that are always set: https://github.com/LazyVim/LazyVim/blob/main/lua/lazyvim/config/autocmds.lua
--
-- Add any additional autocmds here
-- with `vim.api.nvim_create_autocmd`
--
-- Or remove existing autocmds by their group name (which is prefixed with `lazyvim_` for the defaults)
-- e.g. vim.api.nvim_del_augroup_by_name("lazyvim_wrap_spell")

-- load folding

vim.api.nvim_create_autocmd("BufWinLeave", {
  callback = function()
    if vim.bo.buftype == "" and vim.fn.expand("%") ~= "" then
      vim.cmd("mkview!")
    end
  end,
})
vim.api.nvim_create_autocmd("BufWinEnter", {
  callback = function()
    if vim.bo.buftype == "" and vim.fn.expand("%") ~= "" then
      vim.cmd("silent! loadview")
      vim.cmd("normal! zx")
    end
  end,
})

vim.api.nvim_create_augroup("PLSQLComment", { clear = true })

vim.api.nvim_create_autocmd("FileType", {
  group = "PLSQLComment",
  pattern = { "plsql", "sql" }, -- Áp dụng cho file PL/SQL và SQL
  callback = function()
    vim.bo.commentstring = "-- %s"
  end,
})

vim.api.nvim_create_autocmd("FileType", {
  pattern = { "sql", "plsql" },
  callback = function()
    vim.b.autoformat = false
  end,
})

-- Force foldmethod to manual (or indent) after opening a buffer
vim.api.nvim_create_autocmd({ "BufEnter", "BufWinEnter" }, {
  pattern = { "*" },
  callback = function()
    -- Thiết lập phương thức fold bạn muốn (ví dụ: manual, indent, marker)
    vim.opt_local.foldmethod = "manual"
    vim.o.foldlevel = 0
    -- Thêm 'folds' vào danh sách những thứ cần lưu trong view
    vim.opt.viewoptions:append("folds")
    -- Bạn cũng có thể thêm 'cursor' để lưu vị trí con trỏ
    vim.opt.viewoptions:append("cursor")
    vim.o.foldenable = true

    -- Tùy chọn: Xóa biểu thức fold nếu không dùng expr nữa
    vim.opt_local.foldexpr = ""
  end,
})

-- local view_group = vim.api.nvim_create_augroup("AutoView", { clear = true })

-- -- Tự động lưu view (mkview) khi rời khỏi buffer hoặc đóng cửa sổ
-- vim.api.nvim_create_autocmd({ "BufWinLeave", "BufWritePost" }, {
--   group = view_group,
--   pattern = "*",
--   callback = function()
--     -- Chỉ lưu nếu file có tên (không lưu buffer rỗng hay terminal)
--     if vim.fn.expand("%") ~= "" then
--       vim.cmd("mkview")
--     end
--   end,
-- })
--
-- -- Tự động nạp view (loadview) khi mở lại file
-- vim.api.nvim_create_autocmd("BufWinEnter", {
--   group = view_group,
--   pattern = "*",
--   callback = function()
--     if vim.fn.expand("%") ~= "" then
--       -- Dùng silent! để không báo lỗi nếu file chưa có view nào được lưu trước đó
--       vim.cmd("silent! loadview")
--     end
--   end,
-- })
-- Tự động lưu view/folds nhưng bỏ qua terminal và các buffer ảo
local view_group = vim.api.nvim_create_augroup("AutoSaveView", { clear = true })

vim.api.nvim_create_autocmd("BufWinLeave", {
  group = view_group,
  pattern = "*",
  callback = function()
    -- Bỏ qua terminal, floating window, popup hoặc buffer không phải file thật
    local buftype = vim.bo.buftype
    if buftype == "terminal" or buftype == "nofile" or buftype == "quickfix" or buftype == "prompt" then
      return
    end

    -- Bỏ qua buffer không có tên hoặc chưa được lưu trên ổ đĩa
    if vim.fn.expand("%") == "" or not vim.bo.buflisted then
      return
    end

    -- Sử dụng silent! và pcall để chặn văng lỗi nếu đường dẫn không hợp lệ
    pcall(function()
      vim.cmd("silent! mkview")
    end)
  end,
})

-- Tương tự khi loadview (nếu bạn có cấu hình loadview)
vim.api.nvim_create_autocmd("BufWinEnter", {
  group = view_group,
  pattern = "*",
  callback = function()
    local buftype = vim.bo.buftype
    if buftype == "terminal" or buftype == "nofile" or buftype == "quickfix" or buftype == "prompt" then
      return
    end

    pcall(function()
      vim.cmd("silent! loadview")
    end)
  end,
})
-- foldmethod for dbout file
vim.api.nvim_create_autocmd("FileType", {
  pattern = { "dbout" }, --
  callback = function()
    vim.opt_local.foldmethod = "indent"
  end,
})
