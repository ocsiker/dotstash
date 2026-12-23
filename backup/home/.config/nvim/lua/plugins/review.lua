return {
  {
    "ocsiker/review.nvim",
    -- phải khớp với opts.keymaps bên dưới
    keys = {
      { "<leader>ra", desc = "Review: add file" },
      { "<leader>rr", desc = "Review: dashboard" },
      { "<leader>rc", desc = "Review: complete" },
      { "<leader>rp", desc = "Review: postpone" },
      { "<leader>rd", desc = "Review: remove" },
      { "<leader>rC", desc = "Review: clean missing" },
    },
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
