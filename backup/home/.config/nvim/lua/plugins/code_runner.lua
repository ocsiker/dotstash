return {
  "CRAG666/code_runner.nvim",

  keys = {
    { "<leader>Cr", "<cmd>RunCode<CR>", desc = "Run Code" },
    { "<leader>Cf", "<cmd>RunFile<CR>", desc = "Run File" },
    { "<leader>Cx", "<cmd>RunClose<CR>", desc = "Close Runner" },
  },

  opts = function()
    return {
      mode = "float",

      float = {
        border = "rounded",
        height = 0.8,
        width = 0.8,
      },

      filetype = {
        java = function()
          return require("user.java").shell_command()
        end,

        python = "python3 -u",

        c = "cd $dir && gcc $fileName -o $fileNameWithoutExt && $dir/$fileNameWithoutExt",

        cpp = "cd $dir && g++ $fileName -o $fileNameWithoutExt && $dir/$fileNameWithoutExt",
      },
    }
  end,
}
