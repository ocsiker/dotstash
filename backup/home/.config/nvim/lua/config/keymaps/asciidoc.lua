-- dành cho file adoc asciidoc
vim.keymap.set("n", "<leader>tc", function()
  local line = vim.api.nvim_get_current_line()
  if line:match("%[ %]") then
    line = line:gsub("%[ %]", "[x]", 1)
  elseif line:match("%[x%]") then
    line = line:gsub("%[x%]", "[ ]", 1)
  end
  vim.api.nvim_set_current_line(line)
end, { desc = "Toggle checkbox (Normal Mode)" })

-- Tạo file HTML, dùng style.css cùng thư mục nếu có
local function compile_html()
  local file = vim.api.nvim_buf_get_name(0)
  local css = vim.fs.joinpath(vim.fs.dirname(file), "style.css")
  local cmd = { "asciidoctor" }
  if vim.uv.fs_stat(css) then
    vim.list_extend(cmd, { "-a", "stylesheet=" .. css })
  end
  cmd[#cmd + 1] = file

  if vim.fn.executable("asciidoctor") == 0 then
    vim.notify("Chưa cài asciidoctor", vim.log.levels.ERROR)
    return
  end
  vim.cmd("silent update")
  vim.system(cmd, { text = true }, function(out)
    vim.schedule(function()
      if out.code == 0 then
        vim.notify("Đã tạo " .. vim.fn.fnamemodify(file, ":t:r") .. ".html")
      else
        vim.notify("asciidoctor lỗi:\n" .. (out.stderr or ""), vim.log.levels.ERROR)
      end
    end)
  end)
end

-- Mở file HTML đã tạo
local function open_html()
  local html = vim.fn.expand("%:p:r") .. ".html"
  if vim.uv.fs_stat(html) then
    vim.ui.open(html)
  else
    vim.notify("Chưa có file HTML, hãy tạo bằng <leader>ah trước", vim.log.levels.WARN)
  end
end

-- PDF, DOCX và dán ảnh nằm ở lua/plugins/vim-asciidoctor.lua
local filetypes = { "asciidoc", "asciidoctor" }

local function set_keymaps(buf)
  vim.keymap.set("n", "<leader>ah", compile_html, { buffer = buf, desc = "Compile AsciiDoc to HTML" })
  vim.keymap.set("n", "<leader>aH", open_html, { buffer = buf, desc = "Open compiled HTML file" })
end

vim.api.nvim_create_autocmd("FileType", {
  group = vim.api.nvim_create_augroup("AsciidocKeymaps", { clear = true }),
  pattern = filetypes,
  callback = function(ev)
    set_keymaps(ev.buf)
  end,
})

-- File này được nạp sau khi file đầu tiên đã mở, nên gán phím cho các buffer có sẵn
for _, buf in ipairs(vim.api.nvim_list_bufs()) do
  if vim.tbl_contains(filetypes, vim.bo[buf].filetype) then
    set_keymaps(buf)
  end
end
