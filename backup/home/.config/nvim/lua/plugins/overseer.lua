return {
  {
    "stevearc/overseer.nvim",

    opts = {
      templates = {
        "builtin",
        "java",
        "maven_java",
        "gradle_java",
      },
    },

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
          require("overseer").run_task({
            name = "Java Run",
          })
        end,
        desc = "Java Run",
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
        "<cmd>OverseerTaskCancel<CR>",
        desc = "Cancel Task",
      },
    },
  },
}
