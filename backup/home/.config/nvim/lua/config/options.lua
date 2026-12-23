-- Tự nạp trước lazy.nvim. Chỉ ghi những gì KHÁC mặc định của LazyVim:
-- https://github.com/LazyVim/LazyVim/blob/main/lua/lazyvim/config/options.lua

vim.g.maplocalleader = ","

local opt = vim.opt

-- Tự ngắt dòng ở cột 100
opt.textwidth = 100

-- Tiêu đề cửa sổ, hiển thị trong tmux
opt.title = true
opt.titlestring = "%t %m"

-- Fold thủ công, đóng sẵn khi mở file. View được tự lưu trong autocmds.lua;
-- LazyVim không đổi sang fold tự động nhờ lua/plugins/folds.lua.
opt.foldmethod = "manual"
opt.foldlevel = 0
opt.viewoptions = { "folds", "cursor" }

-- smark.nvim gọi table.unpack, hàm này không có sẵn trong LuaJIT
table.unpack = table.unpack or unpack
