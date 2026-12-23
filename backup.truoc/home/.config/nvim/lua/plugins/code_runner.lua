return {
  "CRAG666/code_runner.nvim",

  keys = {
    { "<leader>cr", "<cmd>RunCode<CR>", desc = "Run Code" },
    { "<leader>crf", "<cmd>RunFile<CR>", desc = "Run File" },
    { "<leader>crc", "<cmd>RunClose<CR>", desc = "Close Runner" },
  },

  opts = function()
    -- Tìm project root từ file hiện tại.
    -- Ưu tiên marker của Java project trước.
    local function find_root(patterns)
      if vim.fs.root then
        return vim.fs.root(0, patterns)
      end

      local match = vim.fs.find(patterns, {
        upward = true,
        path = vim.fn.expand("%:p:h"),
      })

      return match[1] and vim.fs.dirname(match[1]) or nil
    end

    local function java_runner()
      local filename = vim.fn.expand("%:t:r")
      local file_dir = vim.fn.expand("%:p:h")

      ---------------------------------------------------------
      -- 1. Gradle
      ---------------------------------------------------------
      local gradle_root = find_root({
        "build.gradle",
        "build.gradle.kts",
        "gradlew",
      })

      if gradle_root then
        local gradlew = vim.fn.filereadable(gradle_root .. "/gradlew") == 1 and "./gradlew" or "gradle"

        return string.format("cd '%s' && %s run", gradle_root, gradlew)
      end

      ---------------------------------------------------------
      -- 2. Maven
      ---------------------------------------------------------
      local maven_root = find_root({
        "pom.xml",
        "mvnw",
      })

      if maven_root then
        local mvnw = vim.fn.filereadable(maven_root .. "/mvnw") == 1 and "./mvnw" or "mvn"

        return string.format("cd '%s' && %s compile exec:java", maven_root, mvnw)
      end

      ---------------------------------------------------------
      -- 3. Java project tự dựng
      --
      -- Root được xác định bằng .classpath / .project
      -- KHÔNG dùng "src" làm root.
      ---------------------------------------------------------
      local java_root = find_root({
        ".classpath",
        ".project",
      })

      if java_root then
        local lines = vim.api.nvim_buf_get_lines(0, 0, 30, false)

        local pkg = nil

        for _, line in ipairs(lines) do
          local match = line:match("^%s*package%s+([%w_%.]+)%s*;")

          if match then
            pkg = match
            break
          end
        end

        if pkg then
          local main_class = pkg .. "." .. filename

          return string.format(
            "cd '%s' && mkdir -p bin && javac -d bin $(find src -name '*.java') && java -cp bin '%s'",
            java_root,
            main_class
          )
        end

        -------------------------------------------------------
        -- Java project nhưng file không có package
        -------------------------------------------------------
        return string.format(
          "cd '%s' && mkdir -p bin && javac -d bin $(find src -name '*.java') && java -cp bin '%s'",
          java_root,
          filename
        )
      end

      ---------------------------------------------------------
      -- 4. Java file đơn lẻ, không thuộc project
      ---------------------------------------------------------
      return string.format("cd '%s' && javac '%s.java' && java '%s'", file_dir, filename, filename)
    end

    return {
      mode = "float",

      float = {
        border = "rounded",
        height = 0.8,
        width = 0.8,
      },

      filetype = {
        java = java_runner,

        python = "python3 -u",

        c = "cd $dir && gcc $fileName -o $fileNameWithoutExt && $dir/$fileNameWithoutExt",

        cpp = "cd $dir && g++ $fileName -o $fileNameWithoutExt && $dir/$fileNameWithoutExt",
      },
    }
  end,
}
