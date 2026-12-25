-- Nhận diện project Java của file đang mở và cho biết lệnh run/build/test.
-- Dùng chung cho Overseer, code_runner, nvim-dap và nvim-jdtls.
local M = {}

local GRADLE = { "build.gradle", "build.gradle.kts" }

local function has(path)
  return vim.uv.fs_stat(path) ~= nil
end

local function contains(path, text)
  return has(path) and table.concat(vim.fn.readfile(path), "\n"):find(text, 1, true) ~= nil
end

-- "com.example.App" từ dòng package và tên file đang mở
function M.main_class()
  local name = vim.fn.expand("%:t:r")
  for _, line in ipairs(vim.api.nvim_buf_get_lines(0, 0, -1, false)) do
    local pkg = line:match("^%s*package%s+([%w_.]+)%s*;")
    if pkg then
      return pkg .. "." .. name
    end
  end
  return name
end

---@return { kind: "gradle"|"maven"|"plain"|"file", root: string, module: string }
function M.project(file)
  local module = vim.fs.root(file, GRADLE)
  if module then
    local root = vim.fs.root(file, { "gradlew" })
      or vim.fs.root(file, { "settings.gradle", "settings.gradle.kts" })
    return { kind = "gradle", root = root or module, module = module }
  end

  module = vim.fs.root(file, { "pom.xml" })
  if module then
    -- Nhiều module: đi lên tới pom.xml ngoài cùng
    local root = module
    while has(vim.fs.dirname(root) .. "/pom.xml") do
      root = vim.fs.dirname(root)
    end
    return { kind = "maven", root = root, module = module }
  end

  local root = vim.fs.root(file, { ".classpath", ".project", ".git" })
  if root and has(root .. "/src") and vim.startswith(file, root .. "/src/") then
    return { kind = "plain", root = root, module = root }
  end

  local dir = vim.fs.dirname(file)
  return { kind = "file", root = dir, module = dir }
end

---@return string cwd, { run: string, build?: string, test?: string } cmds
function M.commands()
  local file = vim.fn.expand("%:p")
  local class = M.main_class()
  local p = M.project(file)

  if p.kind == "gradle" then
    local gradle = has(p.root .. "/gradlew") and "./gradlew" or "gradle"
    local boot = vim.iter(GRADLE):any(function(name)
      return contains(p.module .. "/" .. name, "org.springframework.boot")
    end)
    return p.root, {
      run = gradle .. (boot and " bootRun" or " run"),
      build = gradle .. " build",
      test = gradle .. " test",
    }
  end

  if p.kind == "maven" then
    local mvn = has(p.root .. "/mvnw") and "./mvnw" or "mvn"
    local pom = vim.fn.shellescape(p.module .. "/pom.xml")
    local run
    if contains(p.module .. "/pom.xml", "spring-boot-maven-plugin") then
      run = ("%s -f %s spring-boot:run"):format(mvn, pom)
    elseif p.root == p.module then
      run = ("%s -q compile exec:java -Dexec.mainClass=%s"):format(mvn, class)
    else
      run = ("%s -q install -DskipTests && %s -q -f %s exec:java -Dexec.mainClass=%s"):format(
        mvn,
        mvn,
        pom,
        class
      )
    end
    return p.root, { run = run, build = mvn .. " package", test = mvn .. " test" }
  end

  if p.kind == "plain" then
    local build = "mkdir -p bin && javac -d bin $(find src -name '*.java')"
    return p.root, { run = build .. " && java -cp bin " .. class, build = build }
  end

  return p.root, { run = "java " .. vim.fn.shellescape(file) }
end

-- Một dòng lệnh duy nhất, cho code_runner
function M.shell_command()
  local cwd, cmds = M.commands()
  return ("cd %s && %s"):format(vim.fn.shellescape(cwd), cmds.run)
end

-- Đọc một dòng lỗi của Maven hoặc của javac/Gradle thành một mục quickfix
local function parse_error(line)
  local kind, file, lnum, col, text = line:match("^%[(%u+)%] (.+%.java):%[(%d+),(%d+)%] (.+)$")
  if not file then
    file, lnum, kind, text = line:match("^(%S.*%.java):(%d+): (%a+): (.+)$")
  end
  if file then
    return {
      filename = file,
      lnum = tonumber(lnum),
      col = tonumber(col),
      type = kind:sub(1, 1):upper(),
      text = text,
    }
  end
end

-- Component cho task Overseer: lỗi vào quickfix, chạy lại thì thay task cũ
function M.components()
  return {
    { "on_output_parse", parser = parse_error },
    { "on_result_diagnostics_quickfix", open = true, close = true },
    { "open_output", direction = "dock", on_start = "always" },
    "java_lsp_errors",
    "unique",
    "default",
  }
end

function M.run_task(name)
  vim.cmd("silent! wall")
  require("overseer").run_task({ name = name }, function(task)
    if not task then
      vim.notify("Project này không có task " .. name, vim.log.levels.WARN)
    end
  end)
end

-- Debug thẳng class đang mở, không cần chọn trong danh sách
function M.debug()
  vim.cmd("silent! wall")
  local class, dap = M.main_class(), require("dap")
  require("jdtls.dap").setup_dap_main_class_configs({
    on_ready = function()
      for _, config in ipairs(dap.configurations.java or {}) do
        if config.request == "launch" and config.mainClass == class then
          return dap.run(config)
        end
      end
      vim.notify("Không thấy hàm main trong " .. class, vim.log.levels.WARN)
    end,
  })
end

return M
