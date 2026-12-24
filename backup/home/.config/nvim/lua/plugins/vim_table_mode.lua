return {
  "dhruvasagar/vim-table-mode",
  cmd = {
    "TableModeToggle",
    "TableModeEnable",
    "TableModeDisable",
    "TableModeRealign",
    "Tableize",
    "TableSort",
    "TableAddFormula",
    "TableEvalFormulaLine",
  },
  init = function()
    -- <leader>tt là "Run File" của neotest nên Tableize dùng <leader>tz
    vim.g.table_mode_disable_tableize_mappings = 1
  end,
  keys = {
    { "<leader>tm", "<cmd>TableModeToggle<cr>", desc = "Toggle Table Mode" },
    { "<leader>tz", ":Tableize<cr>", mode = { "n", "x" }, silent = true, desc = "Tableize" },
    { "<leader>T", "<Plug>(table-mode-tableize-delimiter)", mode = "x", desc = "Tableize by Delimiter" },
  },
}
