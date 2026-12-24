return {
  -- 1. Plugin quản lý Database & UI
  {
    "kristijanhusak/vim-dadbod-ui",
    dependencies = {
      { "tpope/vim-dadbod", lazy = true },
      { "kristijanhusak/vim-dadbod-completion", ft = { "sql", "plsql", "mysql" }, lazy = true },
    },
    cmd = {
      "DBUI",
      "DBUIToggle",
      "DBUIAddConnection",
      "DBUIFindBuffer",
    },
    init = function()
      vim.g.db_ui_use_nerd_fonts = 1
      vim.g.db_ui_show_database_icon = 1
      vim.g.db_ui_execute_on_save = 0 -- Chạy query bằng <Leader>S thay vì :w
      vim.g.db_ui_auto_execute_table_helpers = 1
      vim.g.db_ui_win_position = "right"
      vim.g.db_ui_save_location = vim.fn.expand("~/Alpha/sourceCode/sql")

      -- Khuyến nghị: thêm kết nối bằng :DBUIAddConnection thay vì hardcode mật khẩu.
      -- Nếu vẫn muốn khai báo cứng bằng biến môi trường:
      -- vim.g.dbs = {
      --   {
      --     name = "ORCLPDB1_dev",
      --     url = "oracle://dev_user:" .. (os.getenv("ORACLE_DEV_PASS") or "") .. "@localhost:1521/ORCLPDB1",
      --   },
      -- }
    end,
  },

  -- 2. Tích hợp Autocomplete vào nvim-cmp
  {
    "hrsh7th/nvim-cmp",
    optional = true, -- Chỉ áp dụng nếu máy thực sự đang dùng nvim-cmp
    opts = function(_, opts)
      opts.sources = opts.sources or {}
      table.insert(opts.sources, { name = "vim-dadbod-completion" })
    end,
  },
}
