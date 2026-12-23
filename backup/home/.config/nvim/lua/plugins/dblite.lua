return {
  "aaronshahriari/dblite.nvim",
  dependencies = {
    "nvim-lua/plenary.nvim",
  },
  ft = { "sql" }, -- Tự động kích hoạt khi mở file SQL
  cmd = { "DBLite", "DBLiteQuery", "DBLiteConnect" },
  keys = {
    { "<leader>dc", "<cmd>DBLiteConnect<cr>", desc = "DBLite: Connect" },
    { "<leader>dq", "<cmd>DBLiteQuery<cr>", mode = { "n", "v" }, desc = "DBLite: Run Query" },
    { "<leader>do", "<cmd>DBLite<cr>", desc = "DBLite: Toggle Output/Panel" },
  },
  opts = {
    -- Đặt cấu hình driver hoặc kết nối mặc định
    default_driver = "oracle",
    connections = {
      oracle_dev = {
        driver = "oracle",
        -- Định dạng: user/password@host:port/service_name
        -- Khuyên dùng biến môi trường để tránh lộ mật khẩu trong dotfiles
        connection_string = os.getenv("ORACLE_DBLITE_CONN") or "oracle://sys:@@DOTSTASH_3@@@localhost:1521/ORCLPDB1",
      },
    },
  },
  config = function(_, opts)
    require("dblite").setup(opts)
  end,
}
