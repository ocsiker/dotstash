-- jdtls cũng ghi class vào target/, nên Maven có khi bỏ qua bước biên dịch và chỉ báo
-- "Unresolved compilation problem". Khi đó lấy danh sách lỗi từ jdtls.
local TITLE = "Lỗi Java"

return {
  desc = "Đưa lỗi của jdtls vào quickfix khi output không có lỗi nào đọc được",
  constructor = function()
    return {
      on_complete = function(_, _, status, result)
        local severity = vim.diagnostic.severity.ERROR
        local parsed = result and result.diagnostics or {}
        if status == "FAILURE" and #parsed == 0 and #vim.diagnostic.get(nil, { severity = severity }) > 0 then
          local win = vim.api.nvim_get_current_win()
          vim.diagnostic.setqflist({ severity = severity, title = TITLE })
          vim.api.nvim_set_current_win(win)
        elseif status == "SUCCESS" and vim.fn.getqflist({ title = 1 }).title == TITLE then
          vim.cmd("cclose")
        end
      end,
    }
  end,
}
