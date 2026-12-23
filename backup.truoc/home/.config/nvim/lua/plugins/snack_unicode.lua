return {
  {
    "folke/snacks.nvim",
    opts = {
      picker = {
        enabled = true,
      },
    },
  },

  {
    "ecruzolivera/snacks-unicode",
    dependencies = {
      "folke/snacks.nvim",
    },
    event = "VeryLazy",
    cmd = "SnacksUnicodeUpdate",

    config = function()
      require("snacks-unicode").setup()
    end,

    keys = {
      {
        "<leader>fu",
        function()
          Snacks.picker.pick("unicode")
        end,
        desc = "Find Unicode symbol",
      },

      {
        "<leader>fU",
        function()
          Snacks.picker.pick("unicode", {
            categories = { "emoji" },
          })
        end,
        desc = "Find Emoji",
      },
    },
  },
}
