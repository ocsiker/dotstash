return {
  name = "Java Run",

  builder = function()
    local file = vim.fn.expand("%:p")
    local filename = vim.fn.expand("%:t:r")

    -- tìm root project theo .git
    local root = vim.fs.root(file, {
      ".git",
    })

    if not root then
      root = vim.fn.getcwd()
    end

    local src_dir = root .. "/src"
    local bin_dir = root .. "/bin"

    -- đọc package trong file hiện tại
    local package = ""

    for line in io.lines(file) do
      local p = line:match("^package%s+([%w%.]+);")
      if p then
        package = p
        break
      end
    end

    local main

    if package ~= "" then
      main = package .. "." .. filename
    else
      main = filename
    end

    return {
      cmd = {
        "bash",
        "-c",
        string.format(
          [[mkdir -p "%s" && javac -d "%s" $(find "%s" -name "*.java") && java -cp "%s" %s]],
          bin_dir,
          bin_dir,
          src_dir,
          bin_dir,
          main
        ),
      },

      cwd = root,

      components = {
        "default",
        "on_output_quickfix",
        "on_exit_set_status",
      },
    }
  end,

  condition = {
    filetype = { "java" },
  },
}
