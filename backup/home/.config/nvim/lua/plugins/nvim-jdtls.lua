-- Lombok, debug, test và capabilities do extra lang.java của LazyVim lo;
-- ở đây chỉ khác cách tìm project, chỗ lưu workspace và settings.
return {
  "mfussenegger/nvim-jdtls",
  opts = {
    root_dir = function(path)
      return require("jdtls.setup").find_root({
        ".project",
        ".classpath",
        "pom.xml",
        "build.gradle",
        "build.gradle.kts",
        ".git",
      }, path)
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
