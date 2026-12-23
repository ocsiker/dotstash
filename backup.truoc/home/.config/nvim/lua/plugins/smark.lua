return {
  {
    "yutanagano/smark.nvim",
    ft = { "markdown", "text" },

    opts = {
      mappings = {
        format_list = "<leader>mf",
        toggle_ordered = "<leader>mo",
        toggle_completion = "<leader>mx",
        toggle_task = "<leader>mt",
      },

      multiline_requires_whitespace = false,
    },
  },

  {
    "folke/which-key.nvim",
    opts = {
      spec = {
        {
          "<leader>m",
          group = "Markdown",
        },
        {
          "<leader>mf",
          desc = "Format list",
        },
        {
          "<leader>mo",
          desc = "Toggle ordered/unordered list",
        },
        {
          "<leader>mx",
          desc = "Toggle task completion [ ]/[x]",
        },
        {
          "<leader>mt",
          desc = "Toggle list/task list",
        },
      },
    },
  },
}
