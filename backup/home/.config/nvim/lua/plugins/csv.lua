return {
  {
    "chrisbra/csv.vim",
    ft = { "csv", "tsv" },
    init = function()
      vim.g.csv_delim = "\t"
    end,
  },
}
