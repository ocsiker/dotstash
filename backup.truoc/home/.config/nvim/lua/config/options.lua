-- Options are automatically loaded before lazy.nvim startup
-- Default options that are always set: https://github.com/LazyVim/LazyVim/blob/main/lua/lazyvim/config/options.lua
-- Add any additional options here
--
vim.opt.number = true
vim.opt.relativenumber = true
vim.o.background = "dark" -- or "light" for light mode
vim.o.foldmethod = "manual"
vim.o.foldlevel = 0
vim.o.foldenable = true
-- vim.o.foldclose = "all"
vim.o.foldlevelstart = 0
-- remap localleader for nvim
vim.g.maplocalleader = ","
-- tự động ngắt dòng khi 80 ý tự
vim.o.textwidth = 100
-- them title de hien thi trong tmux
vim.opt.title = true
vim.opt.titlestring = "%t %m"

vim.opt.iminsert = 0 -- Không dùng bộ gõ hệ thống khi gõ văn bản
vim.opt.imsearch = 0 -- Không dùng bộ gõ hệ thống khi tìm kiếm
vim.opt.timeoutlen = 300
vim.opt.ttimeoutlen = 100
-- =========================================================
-- TƯỜNG LỬA CHẶN IBUS (SỬA LỖI TYPE & SIGNAL)
-- =========================================================
---@diagnostic disable: duplicate-set-field, param-type-mismatch

-- 1. Chặn hàm cũ (vim.fn.system)
local old_fn_system = vim.fn.system
vim.fn.system = function(cmd, ...)
  -- Kiểm tra nếu cmd là string hoặc table chứa "ibus"
  local cmd_check = type(cmd) == "table" and table.concat(cmd, " ") or cmd
  if type(cmd_check) == "string" and (cmd_check:match("ibus") or cmd_check:match("gsettings")) then
    return "Bamboo::Us\n" -- Trả về string giả lập thành công
  end
  return old_fn_system(cmd, ...)
end

-- 2. Chặn hàm mới (vim.system) - ĐÂY LÀ CÁI BIM.NVIM DÙNG
local old_vim_system = vim.system
vim.system = function(cmd, opts, on_exit)
  -- Chuyển cmd thành chuỗi để kiểm tra
  local cmd_str = ""
  if type(cmd) == "table" then
    cmd_str = table.concat(cmd, " ")
  elseif type(cmd) == "string" then
    cmd_str = cmd
  end

  -- Nếu phát hiện lệnh ibus
  if cmd_str:match("ibus") then
    -- Định nghĩa kết quả thành công giả (Full option để không lỗi type)
    local fake_result = {
      code = 0,
      signal = 0, -- QUAN TRỌNG: Phải có signal = 0 để không bị lỗi Missing field
      stdout = "Bamboo::Us",
      stderr = "",
    }

    -- Tạo một "Process giả"
    local fake_process = {
      pid = 0,
      wait = function()
        return fake_result
      end,
      kill = function() end,
      write = function() end,
      is_closing = function()
        return true
      end,
    }

    -- Gọi callback ngay lập tức (giả lập việc lệnh chạy xong siêu nhanh)
    if on_exit then
      on_exit(fake_result)
    end

    return fake_process
  end

  -- Nếu không phải ibus, chạy lệnh thật
  return old_vim_system(cmd, opts, on_exit)
end

-- 3. Chặn os.execute (Phòng hờ)
local old_os_execute = os.execute
os.execute = function(cmd)
  if type(cmd) == "string" and cmd:match("ibus") then
    return 0 -- Trả về 0 (Thành công)
  end
end
return old_os_execute(cmd)
