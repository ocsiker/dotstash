-- "Java Run", "Java Build", "Java Test": lệnh tùy theo project (Maven, Gradle, src/, một file)
return {
  condition = {
    filetype = { "java" },
  },

  generator = function()
    local java = require("user.java")
    local cwd, cmds = java.commands()

    local tasks = {}
    for _, kind in ipairs({ "run", "build", "test" }) do
      if cmds[kind] then
        table.insert(tasks, {
          name = "Java " .. kind:gsub("^%l", string.upper),
          desc = cmds[kind],
          builder = function()
            return {
              name = ("java %s: %s"):format(kind, vim.fs.basename(cwd)),
              cmd = cmds[kind],
              cwd = cwd,
              components = java.components(),
            }
          end,
        })
      end
    end
    return tasks
  end,
}
