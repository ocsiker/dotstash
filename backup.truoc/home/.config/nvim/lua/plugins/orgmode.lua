return {
  {
    "nvim-orgmode/orgmode",
    event = "VeryLazy",
    ft = { "org" },
    config = function()
      -- Setup orgmode
      require("orgmode").setup({
        org_agenda_files = "~/orgfiles/**/*",
        org_default_notes_file = "~/orgfiles/refile.org",
        -- Nạp cách viết org từ file rieng trong thư mục config
        org_capture_templates = require("config.org_templates"),
        org_todo_keywords = {
          "TODO(t)",
          "IN_PROGRESS(i)",
          "WAITING(w)",
          "|",
          "DONE(d)",
          "CANCELLED(c)",
        },
      })

      -- Experimental LSP support
      vim.lsp.enable("org")
    end,
  },
}
