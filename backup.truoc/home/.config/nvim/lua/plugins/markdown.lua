return {
  {
    "MeanderingProgrammer/render-markdown.nvim",
    ft = { "markdown", "quarto" },
    opts = {
      enabled = true,

      heading = {
        enabled = true,
      },

      code = {
        enabled = true,
      },

      bullet = {
        enabled = true,
      },

      checkbox = {
        enabled = true,
      },

      quote = {
        enabled = true,
      },

      pipe_table = {
        enabled = true,
      },

      link = {
        enabled = true,
      },
    },
    vim.keymap.set("n", "gx", function()
      require("utils.markdown_gx").open()
    end, { buffer = true, silent = true, desc = "Open Markdown link/image in Vivaldi" }),
  },
}
