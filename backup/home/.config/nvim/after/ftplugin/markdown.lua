-- Mở link/ảnh dưới con trỏ bằng Vivaldi
vim.keymap.set("n", "gx", function()
  require("utils.markdown_gx").open()
end, { buffer = true, silent = true, desc = "Open Markdown link/image in Vivaldi" })
