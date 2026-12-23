local M = {}
local providers = require("user.translator.providers")
local secrets = require("user.secrets")

-- ================= CONFIGURATION =================
-- Biến này không còn là local constant nữa để có thể thay đổi
M.config = {
  provider = "groq", -- Mặc định
  -- Khoá được đọc từ biến môi trường hoặc keys.json, xem lua/user/secrets.lua
  keys = {
    groq = secrets.get("GROQ_API_KEY"),
    gemini = secrets.get("GEMINI_API_KEY"),
    openai = secrets.get("OPENAI_API_KEY"),
  },
  prefix = "-> ",
}
-- =================================================

local is_processing = false

-- Hàm hiển thị menu chọn Provider
function M.change_provider(callback)
  local options = vim.tbl_keys(M.config.keys)
  table.sort(options)

  vim.ui.select(options, {
    prompt = "🎮 Chọn AI Provider (Hiện tại: " .. M.config.provider .. "):",
    format_item = function(item)
      if item == M.config.provider then
        return item .. " (Active) ✅"
      end
      return item
    end,
  }, function(choice)
    if choice then
      M.config.provider = choice
      vim.notify("Đã đổi sang: " .. choice, vim.log.levels.INFO)
      -- Nếu có callback (dùng để quay lại vòng lặp dịch), thì gọi nó
      if callback then
        callback()
      end
    end
  end)
end

-- Hàm gọi API (Backend)
local function translate_backend(text, callback)
  local provider_func = providers[M.config.provider]
  local key = M.config.keys[M.config.provider]

  if not provider_func or not key or key == "" then
    vim.notify("Lỗi Key/Provider: " .. M.config.provider, vim.log.levels.ERROR)
    callback(nil)
    return
  end

  vim.notify("Thinking (" .. M.config.provider .. ")...", vim.log.levels.INFO)

  provider_func(text, key, function(results)
    callback(results)
  end)
end

-- ========================================================
-- LOGIC CỐT LÕI: VÒNG LẶP DỊCH -> CHỌN -> ĐỔI API -> DỊCH LẠI
-- ========================================================
local function run_translation_flow(text, on_insert)
  translate_backend(text, function(options)
    -- Nếu lỗi hoặc không có kết quả
    if not options then
      is_processing = false
      return
    end

    -- Thêm lựa chọn ĐỔI API vào cuối danh sách
    local switch_option = "🔄 Đổi API (Đang dùng: " .. M.config.provider .. ")"
    table.insert(options, switch_option)

    vim.ui.select(options, {
      prompt = "Kết quả (" .. M.config.provider .. "):",
      format_item = function(item)
        return item
      end,
    }, function(choice)
      if choice == switch_option then
        -- TRƯỜNG HỢP 1: Người dùng muốn đổi API
        -- Gọi menu chọn API, sau đó gọi lại chính hàm này (Đệ quy)
        M.change_provider(function()
          -- Dịch lại văn bản cũ với API mới
          run_translation_flow(text, on_insert)
        end)
      elseif choice then
        -- TRƯỜNG HỢP 2: Người dùng chọn kết quả dịch
        is_processing = false -- Mở khóa
        on_insert(choice)
      else
        -- TRƯỜNG HỢP 3: Hủy (Esc)
        is_processing = false
      end
    end)
  end)
end

-- ========================================================
-- HÀM TẠO CỬA SỔ INPUT (Giữ nguyên vì đã hoạt động tốt)
-- ========================================================
local function create_floating_input(prompt_text, on_submit)
  local buf = vim.api.nvim_create_buf(false, true)
  local width = 60
  local height = 1
  local ui = vim.api.nvim_list_uis()[1]
  local opts = {
    relative = "editor",
    width = width,
    height = height,
    row = math.floor((ui.height - height) / 2),
    col = math.floor((ui.width - width) / 2),
    style = "minimal",
    border = "rounded",
    title = " " .. prompt_text .. " ",
    title_pos = "center",
  }
  local win = vim.api.nvim_open_win(buf, true, opts)

  vim.api.nvim_set_option_value("keymap", "vietnamese-telex", { buf = buf })
  vim.api.nvim_set_option_value("iminsert", 1, { buf = buf })
  vim.cmd("echo ''") -- Clear cmdline

  vim.keymap.set("i", "<CR>", function()
    local input = vim.api.nvim_buf_get_lines(buf, 0, -1, false)[1] or ""
    vim.api.nvim_win_close(win, true)
    vim.cmd("stopinsert")
    if input ~= "" then
      on_submit(input)
    end
  end, { buffer = buf })

  local close = function()
    vim.cmd("stopinsert")
    vim.api.nvim_win_close(win, true)
  end
  vim.keymap.set("n", "<Esc>", close, { buffer = buf })
  vim.keymap.set("i", "<Esc>", close, { buffer = buf })
  vim.cmd("startinsert")
end

-- CHỨC NĂNG 1: GLOBAL BOX
function M.open_box()
  if is_processing then
    vim.notify("Đang bận...", vim.log.levels.WARN)
    return
  end

  create_floating_input("Nhập (Current: " .. M.config.provider .. ")", function(input)
    is_processing = true
    -- Gọi luồng xử lý thông minh
    run_translation_flow(input, function(final_choice)
      vim.api.nvim_put({ final_choice }, "c", true, true)
    end)
  end)
end

-- 2. SETUP
function M.setup()
  vim.filetype.add({ extension = { evn = "evn" } })

  -- Lệnh 1: Mở hộp thoại dịch
  vim.api.nvim_create_user_command("EvnBox", M.open_box, {})

  -- Lệnh 2: Đổi Provider mặc định
  vim.api.nvim_create_user_command("EvnProvider", function()
    M.change_provider(nil)
  end, {})

  local group = vim.api.nvim_create_augroup("TranslatorAuto", { clear = true })

  -- B. AUTO MODE CHO FILE .EVN
  vim.api.nvim_create_autocmd("FileType", {
    pattern = "evn",
    group = group,
    callback = function()
      vim.api.nvim_create_autocmd("InsertLeave", {
        buffer = 0,
        group = group,
        callback = function()
          if is_processing then
            return
          end
          local cursor = vim.api.nvim_win_get_cursor(0)
          local row = cursor[1] - 1
          local line = vim.api.nvim_buf_get_lines(0, row, row + 1, false)[1]

          if not line or line:match("^%s*$") then
            return
          end
          if line:match("^" .. M.config.prefix) then
            return
          end

          is_processing = true

          -- Gọi luồng xử lý thông minh
          run_translation_flow(line, function(final_choice)
            local final = M.config.prefix .. final_choice
            local next = row + 1
            local next_line = vim.api.nvim_buf_get_lines(0, next, next + 1, false)[1]

            if next_line and next_line:match("^" .. M.config.prefix) then
              vim.api.nvim_buf_set_lines(0, next, next + 1, false, { final })
            else
              vim.api.nvim_buf_set_lines(0, next, next, false, { final })
            end
          end)
        end,
      })
    end,
  })
end

return M
