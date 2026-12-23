return {
  {
    "stevearc/conform.nvim",
    opts = {
      formatters_by_ft = {
        -- Khai báo file sql dùng sqlfluff
        sql = { "sqlfluff" },
        plsql = { "sqlfluff" },
        json = { "prettier" },
        jsonc = { "prettier" },
      },
      formatters = {
        sqlfluff = {
          -- "fix" để sửa lỗi
          -- "--dialect oracle" để hiểu cú pháp Oracle
          -- "-" là ký hiệu báo cho tool đọc từ stdin (bộ nhớ đệm của Neovim)
          args = { "fix", "--dialect", "oracle", "-" },
          stdin = true, -- Quan trọng: Cho phép neovim gửi code qua luồng input
        },
      },
    },
  },
  -- Kiểm tra SQL cũng cần biết dialect, nếu không sqlfluff sẽ báo lỗi
  {
    "mfussenegger/nvim-lint",
    opts = {
      linters = {
        sqlfluff = {
          args = { "lint", "--format=json", "--dialect=oracle", "-" },
        },
      },
    },
  },
}
