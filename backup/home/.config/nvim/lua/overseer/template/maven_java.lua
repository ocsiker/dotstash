-- Chỉ hiện khi file hiện tại nằm trong project Maven
return {
  generator = function(opts)
    local pom = vim.fs.find("pom.xml", { upward = true, type = "file", path = opts.dir })[1]
    if not pom then
      return "Không tìm thấy pom.xml"
    end

    return {
      {
        name = "Maven Run",
        builder = function()
          local path = vim.fn.expand("%:p")
          local main = path:match("src/%w+/java/(.*)%.java$")
          main = main and main:gsub("/", ".") or vim.fn.expand("%:t:r")

          return {
            cmd = { "mvn", "compile", "exec:java", "-Dexec.mainClass=" .. main },
            cwd = vim.fs.dirname(pom),
            components = { "default", "on_output_quickfix", "on_exit_set_status" },
          }
        end,
      },
    }
  end,
}
