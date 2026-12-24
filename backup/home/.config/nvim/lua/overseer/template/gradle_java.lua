-- Chỉ hiện khi file hiện tại nằm trong project Gradle
return {
  generator = function(opts)
    local build = vim.fs.find({ "build.gradle", "build.gradle.kts" }, {
      upward = true,
      type = "file",
      path = opts.dir,
    })[1]
    if not build then
      return "Không tìm thấy build.gradle"
    end

    return {
      {
        name = "Gradle Run",
        builder = function()
          local cwd = vim.fs.dirname(build)
          -- gradlew thường nằm ở thư mục gốc của project nhiều module
          local wrapper = vim.fs.find("gradlew", { upward = true, type = "file", path = cwd })[1]
          return {
            cmd = { wrapper or "gradle", "run" },
            cwd = cwd,
            components = { "default", "on_output_quickfix", "on_exit_set_status" },
          }
        end,
      },
    }
  end,
}
