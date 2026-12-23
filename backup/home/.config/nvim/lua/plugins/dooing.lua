return {
  {
    "atiladefreitas/dooing",
    -- vẫn nạp sau khi mở Neovim để còn báo việc đến hạn
    event = "VeryLazy",
    init = function()
      -- plugin tự setup thêm một lần với phím mặc định và báo việc hai lần
      vim.g.loaded_dooing = 1
    end,
    config = function()
      require("dooing").setup({
        -- nhóm <leader>v ("việc"); <leader>t dành cho chạy test
        keymaps = {
          toggle_window = "<leader>vv",
          open_project_todo = "<leader>vp",
          show_due_notification = "<leader>vn",
        },

        -- Priority settings
        scratchpad = {
          syntax_highlight = "markdown",
        },

        priorities = {
          {
            name = "Critical",
            weight = 1,
          },
          {
            name = "urgent",
            weight = 2,
          },
          {
            name = "important",
            weight = 3,
          },
          {
            name = "soon",
            weight = 4,
          },
          {
            name = "minor",
            weight = 5,
          },
          {
            name = "later",
            weight = 6,
          },
        },
        priority_groups = {
          critical = {
            members = { "Critical" },
            color = "#FF0000", -- Đỏ (Critical, cao nhất)
            hl_group = nil,
          },
          urgent = {
            members = { "urgent" },
            color = "#FF7F7F", -- Đỏ nhạt (Urgent, khẩn cấp)
            hl_group = nil,
          },
          important = {
            members = { "important" },
            color = "#FFD700", -- Vàng (Soon, sớm)
            hl_group = nil,
          },
          soon = {
            members = { "soon" },
            color = "#FFA500", -- Cam (Important, quan trọng)
            hl_group = nil,
          },
          minor = {
            members = { "minor" },
            color = "#ADD8E6", -- Xanh dương nhạt (Minimal Priority)
            hl_group = nil,
          },
          later = {
            members = { "later" },
            color = "#808080", -- Xám (Minor, ít quan trọng)
            hl_group = nil,
          },
        },
        -- your custom config here (optional)
      })
    end,
  },
  {
    "folke/which-key.nvim",
    optional = true,
    opts = { spec = { { "<leader>v", group = "việc (dooing)" } } },
  },
}
