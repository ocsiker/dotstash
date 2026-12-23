return {
  {
    "mfussenegger/nvim-jdtls",

    ft = "java",

    config = function()
      local jdtls = require("jdtls")
      local jdtls_setup = require("jdtls.setup")

      local function attach_jdtls()
        ------------------------------------------------------------------
        -- 1. Tìm Java project root
        ------------------------------------------------------------------
        local root_dir = jdtls_setup.find_root({
          ".project",
          ".classpath",
          "pom.xml",
          "build.gradle",
          "build.gradle.kts",
          ".git",
        })

        if not root_dir then
          return
        end

        ------------------------------------------------------------------
        -- 2. Workspace riêng cho từng Java project
        ------------------------------------------------------------------
        local workspace_name = root_dir:gsub("[/:]", "_")
        local workspace_dir = vim.fn.stdpath("cache") .. "/jdtls-workspace/" .. workspace_name

        ------------------------------------------------------------------
        -- 3. JDTLS command
        ------------------------------------------------------------------
        local cmd = {
          "jdtls",
          "-data",
          workspace_dir,
        }

        ------------------------------------------------------------------
        -- 4. JDTLS configuration
        ------------------------------------------------------------------
        local config = {
          cmd = cmd,

          root_dir = root_dir,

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

          init_options = {
            bundles = {},
          },

          capabilities = vim.lsp.protocol.make_client_capabilities(),
        }

        ------------------------------------------------------------------
        -- 5. Start / attach JDTLS cho buffer hiện tại
        ------------------------------------------------------------------
        jdtls.start_or_attach(config)
      end

      ------------------------------------------------------------------
      -- Gọi lại mỗi khi mở 1 file java (buffer mới / project mới)
      ------------------------------------------------------------------
      vim.api.nvim_create_autocmd("FileType", {
        pattern = "java",
        callback = attach_jdtls,
      })

      -- Chạy ngay cho buffer java đầu tiên (lúc config() được gọi)
      attach_jdtls()
    end,
  },
}
