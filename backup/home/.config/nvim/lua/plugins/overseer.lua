return {
  {
    "stevearc/overseer.nvim",

    -- Mẫu task riêng nằm trong lua/overseer/template/, Overseer tự nạp.
    opts = {},

    keys = {

      {
        "<leader>Cm",
        function()
          require("overseer").run_task({
            name = "Maven Run",
          })
        end,
        desc = "Maven Run",
      },

      {
        "<leader>Cg",
        function()
          require("overseer").run_task({
            name = "Gradle Run",
          })
        end,
        desc = "Gradle Run",
      },

      {
        "<leader>Cj",
        function()
          require("user.java").run_task("Java Run")
        end,
        desc = "Java Run",
      },

      {
        "<leader>Cb",
        function()
          require("user.java").run_task("Java Build")
        end,
        desc = "Java Build",
      },

      {
        "<leader>CT",
        function()
          require("user.java").run_task("Java Test")
        end,
        desc = "Java Test",
      },

      {
        "<leader>Cd",
        function()
          require("user.java").debug()
        end,
        desc = "Java Debug",
        ft = "java",
      },

      {
        "<leader>Ct",
        "<cmd>OverseerToggle<CR>",
        desc = "Toggle Overseer",
      },

      {
        "<leader>Ca",
        "<cmd>OverseerTaskAction<CR>",
        desc = "Task Action",
      },

      {
        "<leader>Cc",
        function()
          local tasks = require("overseer").list_tasks({ status = "RUNNING" })
          if #tasks == 0 then
            vim.notify("Không có task nào đang chạy", vim.log.levels.WARN)
          end
          for _, task in ipairs(tasks) do
            task:stop()
          end
        end,
        desc = "Stop running tasks",
      },
    },
  },

  {
    "folke/which-key.nvim",
    optional = true,
    opts = { spec = { { "<leader>C", group = "run code" } } },
  },
}
