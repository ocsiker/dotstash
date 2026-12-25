-- Lombok, debug, test và capabilities do extra lang.java của LazyVim lo;
-- ở đây chỉ khác cách tìm project, chỗ lưu workspace và settings.
local JVM = "/usr/lib/jvm/java-%d-openjdk-amd64"

-- Các JDK trên máy, để jdtls dùng đúng bản mà từng project yêu cầu
local runtimes = {}
for _, version in ipairs({ 17, 21, 25 }) do
  local path = JVM:format(version)
  if vim.uv.fs_stat(path .. "/bin/javac") then
    table.insert(runtimes, { name = "JavaSE-" .. version, path = path })
  end
end

return {
  "mfussenegger/nvim-jdtls",
  opts = {
    jdtls = function(config)
      -- Mason chưa cài được jdtls thì dùng bản cài tay trong ~/.local/share/jdtls
      if config.cmd[1] == "" then
        config.cmd[1] = vim.fn.expand("~/.local/share/jdtls/bin/jdtls")
      end
      config.cmd = vim.tbl_filter(function(arg)
        local agent = arg:match("^%-%-jvm%-arg=%-javaagent:(.+)$")
        return not agent or vim.uv.fs_stat(agent) ~= nil
      end, config.cmd)

      -- jdtls cần Java 25 để chạy, dù mặc định của máy là bản khác
      local java = JVM:format(25) .. "/bin/java"
      if vim.fn.executable(java) == 1 then
        vim.list_extend(config.cmd, { "--java-executable", java })
      end

      -- Project không dùng Maven/Gradle: báo cho jdtls biết code nằm trong src/
      if config.root_dir and require("user.java").project(config.root_dir .. "/src/x").kind == "plain" then
        config.settings = vim.tbl_deep_extend("force", config.settings, {
          java = { project = { sourcePaths = { "src" } } },
        })
      end
      return config
    end,

    -- Project nhiều module thì lấy thư mục ngoài cùng để các module thấy nhau
    root_dir = function(path)
      local project = require("user.java").project(path)
      if project.kind == "file" then
        return vim.fs.root(path, ".git") or project.root
      end
      return project.root
    end,

    -- Dùng cả đường dẫn để hai project trùng tên không chung workspace
    project_name = function(root_dir)
      return root_dir and (root_dir:gsub("[/:]", "_"))
    end,
    jdtls_workspace_dir = function(project_name)
      return vim.fn.stdpath("cache") .. "/jdtls-workspace/" .. project_name
    end,

    settings = {
      java = {
        eclipse = {
          downloadSources = true,
        },

        configuration = {
          updateBuildConfiguration = "automatic",
          runtimes = runtimes,
        },

        maven = {
          downloadSources = true,
        },

        implementationsCodeLens = {
          enabled = true,
        },

        referencesCodeLens = {
          enabled = true,
        },

        references = {
          includeDecompiledSources = true,
        },

        signatureHelp = {
          enabled = true,
        },

        contentProvider = {
          preferred = "fernflower",
        },

        completion = {
          favoriteStaticMembers = {},
        },
      },
    },
  },
}
