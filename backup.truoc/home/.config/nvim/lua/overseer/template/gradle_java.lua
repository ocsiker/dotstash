return {
  name = "Gradle Run",

  builder = function()
    return {
      cmd = {
        "./gradlew",
        "run",
      },

      components = {
        "default",
        "on_output_quickfix",
        "on_exit_set_status",
      },
    }
  end,

  condition = {
    file_exists = "build.gradle",
  },
}
