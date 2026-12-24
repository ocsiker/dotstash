return {
  "saghen/blink.cmp",
  dependencies = {
    { "saghen/blink.compat", opts = { impersonate_nvim_cmp = true } },
    { "hrsh7th/cmp-emoji" },
  },
  opts = {
    -- lsp, path, snippets (LuaSnip), buffer và dadbod đã được LazyVim bật sẵn.
    -- Nguồn cho SQL/PLSQL nằm ở oravim.lua.
    sources = {
      compat = { "emoji" },
    },
    -- 'default' for mappings similar to built-in completion
    -- 'super-tab' for mappings similar to vscode (tab to accept, arrow keys to navigate)
    -- 'enter' for mappings similar to 'super-tab' but with 'enter' to accept
    -- see the "default configuration" section below for full documentation on how to define
    -- your own keymap.

    keymap = {
      preset = "enter",
      ["<Tab>"] = { "snippet_forward", "select_next", "fallback" },
      ["<S-Tab>"] = { "snippet_backward", "select_prev", "fallback" },
      ["<C-space>"] = { "show", "show_documentation", "hide_documentation", "fallback" },
      ["<C-e>"] = { "hide", "fallback" },
      ["<Esc>"] = { "cancel", "fallback" }, -- thêm dòng này
      ["<C-u>"] = { "scroll_documentation_up", "fallback" },
      ["<C-b>"] = { "scroll_documentation_down", "fallback" },
    },
  },
}
