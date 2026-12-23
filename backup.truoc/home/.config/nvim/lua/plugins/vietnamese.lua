-- how to switch from eng to vi
return {
  "sontungexpt/vietnamese.nvim",
  lazy = false,
  dependencies = {
    "sontungexpt/bim.nvim",
  },
  config = function()
    -- 1. Setup Plugin
    require("vietnamese").setup({
      enabled = true, -- Mặc định bật khi vào Neovim
      input_method = "telex",
      orthography = "modern",
      excluded = { "password", "checkhealth" }, -- Loại bỏ các buffer nhạy cảm
      custom_methods = {},
    })

    -- 2. Biến trạng thái cục bộ (Không dùng _G để tránh rác global)
    -- Mặc định setup là enabled = true nên biến này cũng phải là true
    vim.g.vietnamese_enabled = true

    -- 3. Hàm Toggle sạch sẽ hơn
    local function toggle_vietnamese()
      -- Gọi lệnh Toggle của plugin
      vim.cmd("VietnameseToggle")

      -- Đảo ngược trạng thái biến cờ để update UI
      vim.g.vietnamese_enabled = not vim.g.vietnamese_enabled

      -- Thông báo nhỏ (dùng vim.notify để đẹp hơn nếu có plugin notify)
      local msg = vim.g.vietnamese_enabled and "Tiếng Việt: ON" or "Tiếng Việt: OFF"
      local level = vim.g.vietnamese_enabled and vim.log.levels.INFO or vim.log.levels.WARN
      vim.notify(msg, level, { title = "Bộ gõ Vim" })

      -- Refresh Lualine (nếu đang dùng)
      local ok, lualine = pcall(require, "lualine")
      if ok then
        lualine.refresh()
      end
    end

    -- 4. Map phím (Đã đổi <C-i> thành <C-n> để tránh lỗi phím TAB)
    -- Bạn có thể đổi lại <C-i> nếu terminal của bạn hỗ trợ tách biệt Tab và Ctrl-i
    vim.keymap.set("n", "<C-n>", toggle_vietnamese, { desc = "Bật/Tắt Tiếng Việt" })
    vim.keymap.set("i", "<C-n>", toggle_vietnamese, { desc = "Bật/Tắt Tiếng Việt" })

    -- 5. Tự động tắt IBus hệ thống khi vào Neovim (Optional)
    -- Đoạn này giúp giảm xung đột với IBus Bamboo/Unikey
    local grp = vim.api.nvim_create_augroup("VietnameseIME_Auto", { clear = true })
    vim.api.nvim_create_autocmd("VimEnter", {
      group = grp,
      callback = function()
        -- Cố gắng tắt IBus khi vào Vim (chuyển sang engine tiếng Anh)
        -- Lưu ý: Cần cài ibus và cấu hình đúng engine
        vim.fn.system("ibus engine xkb:us::eng")
      end,
    })
  end,
}
