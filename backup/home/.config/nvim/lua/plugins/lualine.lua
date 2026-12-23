return {
  {
    "nvim-lualine/lualine.nvim",
    opts = function(_, opts)
      local vn_component = {
        function()
          return require("vietnamese.config").is_enabled() and "VN" or "EN"
        end,
        color = { fg = "#ff9e64", gui = "bold" },
      }

      -- Chèn vào lualine_x (bên phải)
      table.insert(opts.sections.lualine_x, 1, vn_component)
    end,
  },
}
