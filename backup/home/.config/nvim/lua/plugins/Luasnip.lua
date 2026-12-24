return {
  "L3MON4D3/LuaSnip",
  lazy = true,
  version = "v2.2",
  build = "make install_jsregexp",
  dependencies = {
    {
      "rafamadriz/friendly-snippets",
      config = function()
        require("luasnip.loaders.from_vscode").lazy_load({
          paths = { "~/Alpha/sourceCode/snippets/friendly-snippets" },
        })
      end,
    },
    { "honza/vim-snippets" },
  },
  opts = {
    history = true,
    -- theo dõi cursor để biết khi nào thực sự rời khỏi vùng snippet
    region_check_events = "CursorMoved,CursorMovedI",
    -- chỉ xoá node khi buffer thay đổi thật sự VÀ khi rời Insert mode
    delete_check_events = "TextChanged,InsertLeave",
    enable_autosnippets = true,
  },
  config = function(_, opts)
    require("luasnip").config.setup(opts)

    -- load snipmate snippets
    require("luasnip.loaders.from_snipmate").load({
      paths = { "~/Alpha/sourceCode/snippets/Hsnippets" },
    })

    -- filetype extend
    require("luasnip").filetype_extend("uml", { "plantuml" })
    require("luasnip").filetype_extend("sql", { "mysql" })
    require("luasnip").filetype_extend("plsql", { "sql" })

    -- các command tiện ích
    vim.api.nvim_create_user_command("LuaSnipEdit", function()
      require("luasnip.loaders").edit_snippet_files()
    end, {})
  end,
}
