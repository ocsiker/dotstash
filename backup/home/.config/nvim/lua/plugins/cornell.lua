return {
  {
    "ocsiker/cornell.nvim",
    event = "VeryLazy",
    cmd = "Cornell",
    opts = {},
  },
  {
    "folke/which-key.nvim",
    optional = true,
    opts = { spec = { { "<leader>k", group = "cornell" } } },
  },
}
