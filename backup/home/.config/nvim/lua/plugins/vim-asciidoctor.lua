return {
  "habamax/vim-asciidoctor",
  -- plugin này đặt filetype là "asciidoctor"; khai báo ft để mọi file .adoc
  -- đều nhận đúng filetype, kể cả file đầu tiên mở từ dòng lệnh
  ft = "asciidoctor",
  keys = {
    { "<leader>aP", "<cmd>AsciidoctorOpenPDF<cr>", ft = "asciidoctor", desc = "Open PDF" },
    { "<leader>aX", "<cmd>AsciidoctorOpenDOCX<cr>", ft = "asciidoctor", desc = "Open DOCX" },
    { "<leader>ap", "<cmd>Asciidoctor2PDF<cr>", ft = "asciidoctor", desc = "Compile AsciiDoc to PDF" },
    { "<leader>ax", "<cmd>Asciidoctor2DOCX<cr>", ft = "asciidoctor", desc = "Compile AsciiDoc to DOCX" },
    { "<leader>p", "<cmd>AsciidoctorPasteImage<cr>", ft = "asciidoctor", desc = "Paste image" },
  },
}
