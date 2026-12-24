-- 1. Plugin chính: oravim.nvim
return {
  {
    "ocsiker/oravim.nvim",
    dependencies = {
      "KaravellasYiannis/blink-cmp-plsql.nvim", -- Tùy chọn: gợi ý từ khóa PL/SQL
    },
    cmd = { "OraConnect", "OraToggle", "OraSave" },
    ft = { "sql", "plsql" },
    config = function()
      require("oravim").setup({
        drawer = { width = 30 },
      })
      vim.env.SQLPATH = vim.fn.expand("~/.sqlcl")
      -- format ket quả
      --
      -- Phím tắt chạy truy vấn (chỉ áp dụng trong buffer SQL/PLSQL)
      vim.api.nvim_create_autocmd("FileType", {
        pattern = { "sql", "plsql" },
        callback = function(ev)
          local opts = { buffer = ev.buf, silent = true }

          -- Chạy toàn bộ buffer hiện tại (<leader>or)
          vim.keymap.set("n", "<leader>R", function()
            require("oravim").run()
          end, vim.tbl_extend("force", opts, { desc = "Oravim: Run buffer" }))

          -- Bôi đen đoạn SQL cần chạy rồi bấm <leader>or (khắc phục việc chạy cả file có nhiều SELECT)
          vim.keymap.set("v", "<leader>R", function()
            require("oravim").run({ selection = true })
          end, vim.tbl_extend("force", opts, { desc = "Oravim: Run selection" }))

          -- Chạy dạng bảng căn cột đẹp (pretty output)
          vim.keymap.set("n", "<leader>orp", function()
            require("oravim").run({ pretty_result = true })
          end, vim.tbl_extend("force", opts, { desc = "Oravim: Run pretty" }))

          vim.keymap.set("v", "<leader>orp", function()
            require("oravim").run({ selection = true, pretty_result = true })
          end, vim.tbl_extend("force", opts, { desc = "Oravim: Run selection pretty" }))
        end,
      })
    end,
    keys = {
      { "<leader>orl", ":OraRun ", desc = "Oravim: Chạy theo dòng" },
      { "<leader>ort", "<cmd>OraToggle<cr>", desc = "Oravim: Mở/Đóng Schema Drawer" },
      { "<leader>ors", "<cmd>OraSave<cr>", desc = "Oravim: Lưu câu truy vấn" },
      {
        "<leader>orc",
        function()
          local connections = {
            { name = "ORCL_CDB", dsn = os.getenv("ORA_CDB") },
            { name = "ORA_PDB1_SYS", dsn = os.getenv("ORA_PDB1_SYS") },
            { name = "ORA_PDB1_OCSIKER", dsn = os.getenv("ORA_PDB1_OCSIKER") },
            { name = "ORA_PDB1_DEV_USER", dsn = os.getenv("ORA_PDB1_DEV_USER") },
          }

          vim.ui.select(connections, {
            prompt = "Chọn Oracle Database:",
            format_item = function(item)
              return item.name
            end,
          }, function(choice)
            if not choice then
              return
            end
            if not choice.dsn or choice.dsn == "" then
              vim.notify("Chưa cấu hình biến môi trường cho " .. choice.name, vim.log.levels.ERROR)
              return
            end
            vim.cmd("OraConnect " .. choice.dsn)
          end)
        end,
        desc = "Oravim: Chọn Database Connection",
      },
    },
  },

  -- 2. Tích hợp autocomplete vào blink.cmp của LazyVim
  {
    "saghen/blink.cmp",
    opts = {
      sources = {
        per_filetype = {
          sql = { "oravim", "plsql", inherit_defaults = true },
          plsql = { "oravim", "plsql", inherit_defaults = true },
        },
        providers = {
          oravim = {
            name = "oravim",
            module = "oravim.blink",
            opts = { filetypes = { "sql", "plsql" } },
          },
          plsql = {
            name = "plsql",
            module = "blink-cmp-plsql",
          },
        },
      },
    },
  },

  -- 3. Dùng snippet sql trong buffer plsql
  {
    "L3MON4D3/LuaSnip",
    optional = true,
    opts = function()
      require("luasnip").filetype_extend("plsql", { "sql" })
    end,
  },
}
