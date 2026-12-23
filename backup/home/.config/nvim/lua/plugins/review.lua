return {
  {
    "ocsiker/review.nvim",
    lazy = false,
    opts = {
      intervals = {
        1,
        3,
        7,
        14,
        30,
        60,
      },

      keymaps = {
        add = "<leader>ra",
        dashboard = "<leader>rr",
        complete = "<leader>rc",
        postpone = "<leader>rp",
        remove = "<leader>rd",
        clean = "<leader>rC",
      },
    },

    dependencies = {
      "nvim-telescope/telescope.nvim",
    },
  },
}
