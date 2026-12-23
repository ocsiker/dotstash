; Thay cho query vim của rainbow-delimiters.nvim. Bản gốc còn dùng tên node cũ
; ("dictionnary") nên báo lỗi với parser vim mới.
; Dùng (_) thay cho tên node để chạy được với cả parser cũ và mới.
; Xoá file này khi plugin đã sửa.

(_
  "[" @delimiter
  "]" @delimiter) @container

(_
  "{" @delimiter
  "}" @delimiter) @container

(_
  "(" @delimiter
  ")" @delimiter) @container
