return {
  {
    "3rd/image.nvim",
    ft = { "markdown", "asciidoc", "asciidoctor" },

    opts = {
      backend = "ueberzug",
      processor = "magick_cli",

      integrations = {
        markdown = {
          enabled = true,
          clear_in_insert_mode = true,
          download_remote_images = false,
          only_render_image_at_cursor = false,
          floating_windows = false,
          filetypes = { "markdown" },
        },
      },

      max_width_window_percentage = 50,
      max_height_window_percentage = 50,
      --
      -- Không để text nằm dưới ảnh
      window_overlap_clear_enabled = true,
    },
  },

  {
    "MeanderingProgrammer/render-markdown.nvim",
    opts = {
      file_types = { "markdown" },
    },
  },
}
