return {
  {
    "evn-translator",
    dir = vim.fn.stdpath("config") .. "/lua/user",
    lazy = false,
    keys = {
      -- Phím cũ: Mở hộp dịch
      { "<localleader>tt", "<cmd>EvnBox<cr>", desc = "Dịch Việt -> Anh" },

      -- PHÍM MỚI: Chọn API mặc định (Ví dụ: Space + t + p)
      { "<localleader>tp", "<cmd>EvnProvider<cr>", desc = "Chọn AI Provider" },
    },
    config = function()
      require("user.translator").setup()
    end,
  },
}
