-- Gõ tiếng Việt ngay trong Neovim, <C-n> để bật/tắt.
-- Plugin tự nhận fcitx5: chuyển sang keyboard-us khi vào Neovim và trả lại
-- bộ gõ cũ khi rời đi.
return {
  "sontungexpt/vietnamese.nvim",
  lazy = false,
  dependencies = { "sontungexpt/bim.nvim" },
  opts = {
    enabled = true,
    input_method = "telex",
    orthography = "modern",
    excluded = {
      filetypes = { "help", "checkhealth", "password" },
      buftypes = { "nowrite", "quickfix", "prompt" },
    },
  },
  config = function(_, opts)
    require("vietnamese").setup(opts)

    vim.keymap.set({ "n", "i" }, "<C-n>", function()
      vim.cmd("VietnameseToggle")
      -- vẽ lại chỉ báo VN/EN (lua/plugins/lualine.lua)
      local ok, lualine = pcall(require, "lualine")
      if ok then
        lualine.refresh()
      end
    end, { desc = "Bật/Tắt Tiếng Việt" })

    -- Plugin trả lại bộ gõ bằng lệnh bất đồng bộ nên không kịp chạy khi thoát
    vim.api.nvim_create_autocmd("VimLeavePre", {
      group = vim.api.nvim_create_augroup("user_fcitx_restore", { clear = true }),
      callback = function()
        local ime = require("vietnamese.system-ime")
        if ime.backend and ime.backend.name == "Fcitx5" and ime.current_mode == "inactive" and ime.prev_state then
          vim.system({ "fcitx5-remote", "-s", ime.prev_state }):wait(500)
        end
      end,
    })
  end,
}
