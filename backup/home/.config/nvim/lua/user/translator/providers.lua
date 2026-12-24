local M = {}

-- Prompt chuẩn để ép AI trả về nhiều lựa chọn
local SYSTEM_PROMPT =
  "Translate Vietnamese to English. Provide 5 distinct variations (Professional, Casual, Variable_Naming_Style, Concise, Idiomatic). Output ONLY the translations, one per line. No numbering."

-- 1. Cấu hình cho GROQ (Siêu nhanh)
function M.groq(text, api_key, callback)
  local url = "https://api.groq.com/openai/v1/chat/completions"
  local payload = vim.json.encode({
    model = "llama-3.3-70b-versatile",
    messages = {
      { role = "system", content = SYSTEM_PROMPT },
      { role = "user", content = text },
    },
    temperature = 0.7,
  })

  M.execute_curl(url, api_key, payload, function(json)
    if json.choices and json.choices[1] then
      return json.choices[1].message.content
    end
  end, callback)
end

-- 2. Cấu hình cho GOOGLE GEMINI (Miễn phí)
function M.gemini(text, api_key, callback)
  local url = "https://generativelanguage.googleapis.com/v1beta/models/gemini-1.5-flash:generateContent?key=" .. api_key
  local payload = vim.json.encode({
    contents = {
      { parts = { { text = SYSTEM_PROMPT .. "\nText: " .. text } } },
    },
  })

  M.execute_curl(url, nil, payload, function(json)
    if json.candidates and json.candidates[1] then
      return json.candidates[1].content.parts[1].text
    end
  end, callback)
end

-- 3. Cấu hình cho OPENAI (Chuẩn mực)
function M.openai(text, api_key, callback)
  local url = "https://api.openai.com/v1/chat/completions"
  local payload = vim.json.encode({
    model = "gpt-4o-mini",
    messages = {
      { role = "system", content = SYSTEM_PROMPT },
      { role = "user", content = text },
    },
    temperature = 0.7,
  })

  M.execute_curl(url, api_key, payload, function(json)
    if json.choices and json.choices[1] then
      return json.choices[1].message.content
    end
  end, callback)
end

-- HÀM CURL CHUNG (CORE)
function M.execute_curl(url, token, payload, parser_func, callback)
  local args = { "curl", "-s", "-X", "POST", url, "-H", "Content-Type: application/json", "-d", payload }

  -- Nếu có token (Gemini dùng key trên URL nên token = nil)
  if token then
    table.insert(args, "-H")
    table.insert(args, "Authorization: Bearer " .. token)
  end

  vim.system(args, { text = true }, function(obj)
    vim.schedule(function()
      if obj.code ~= 0 then
        vim.notify("Curl Error: " .. obj.code, vim.log.levels.ERROR)
        callback(nil)
        return
      end

      local ok, json = pcall(vim.json.decode, obj.stdout)
      if not ok or json.error then
        vim.notify("API Error: " .. (json and json.error.message or "Parse error"), vim.log.levels.ERROR)
        callback(nil)
        return
      end

      -- Parse dữ liệu thô thành text
      local raw_content = parser_func(json)
      if not raw_content then
        callback(nil)
        return
      end

      -- Tách dòng thành mảng
      local options = {}
      for s in raw_content:gmatch("[^\r\n]+") do
        local clean = s:gsub("^[%d%-%.%s%*]+", ""):gsub('^"(.*)"$', "%1") -- Cleanup
        if clean ~= "" then
          table.insert(options, clean)
        end
      end
      callback(options)
    end)
  end)
end

return M
