-- ~/.config/nvim/lua/config/org_templates.lua
-- config nội dung các cách làm nhanh cho orgmode
-- đọc thêm tại link dưới
-- https://share.gemini.google/slTMAdI0hYE7
return {
  e = {
    description = "English SRS Task",
    template = "* TODO Ôn tập %^{Tên bài học}\n  SCHEDULED: %^t\n  :PROPERTIES:\n  :SRS_STAGE: 1\n  :FILE_PATH: %^{Đường dẫn file .adoc}\n  :END:\n  Link bài học: %a",
    target = "~/orgfiles/english_srs.org",
  },
  t = {
    description = "Quick Task",
    template = "* TODO %?\n  SCHEDULED: %^t",
    target = "~/orgfiles/refile.org",
  },
}
