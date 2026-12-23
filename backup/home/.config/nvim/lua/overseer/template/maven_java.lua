return {
  name = "Maven Run",

  builder = function()
    local root = vim.fn.getcwd()

    -- tìm thư mục chứa pom.xml
    local pom = vim.fs.find("pom.xml", {
      upward = true,
      path = vim.fn.expand("%:p:h"),
    })[1]

    if pom then
      root = vim.fs.dirname(pom)
    end

    local path = vim.fn.expand("%:p")

    local main = path:match("java/(.*)%.java")

    if main then
      main = main:gsub("/", ".")
    else
      main = vim.fn.expand("%:t:r")
    end

    return {
      cmd = {
        "mvn",
        "compile",
        "exec:java",
        "-Dexec.mainClass=" .. main,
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
    file_exists = "pom.xml",
  },
}
