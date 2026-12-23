return {
  "azabiong/vim-highlighter",
  lazy = false,
  init = function()
    local hl_dir = vim.fs.normalize(vim.fn.stdpath("data") .. "/highlighter")
    vim.fn.mkdir(hl_dir, "p")
    vim.cmd("let HiKeywords = '" .. hl_dir .. "'")

    vim.cmd([[
      let HiSet   = '<Plug>(HiSet)'
      let HiSetSL = '<Plug>(HiSetSL)'
      let HiErase = '<Plug>(HiErase)'
      let HiClear = '<Plug>(HiClear)'
      let HiFind  = '<Plug>(HiFind)'
    ]])
  end,
  config = function()
    local hl_dir = vim.fs.normalize(vim.fn.stdpath("data") .. "/highlighter")

    -- 1. BẢNG MÀU TÙY CHỌN
    local function apply_colors()
      vim.cmd([[
        hi HiColor1  guibg=#E5C07B guifg=#1E1E2E gui=bold
        hi HiColor2  guibg=#98C379 guifg=#1E1E2E gui=bold
        hi HiColor3  guibg=#61AFEF guifg=#1E1E2E gui=bold
        hi HiColor4  guibg=#E06C75 guifg=#FFFFFF gui=bold
        hi HiColor5  guibg=#C678DD guifg=#FFFFFF gui=bold

        hi HiColor80 guibg=#E5C07B guifg=#1E1E2E gui=bold
        hi HiColor81 guibg=#98C379 guifg=#1E1E2E gui=bold
        hi HiColor82 guibg=#61AFEF guifg=#1E1E2E gui=bold
        hi HiColor83 guibg=#E06C75 guifg=#FFFFFF gui=bold
        hi HiColor84 guibg=#C678DD guifg=#FFFFFF gui=bold
      ]])
    end
    apply_colors()

    local augroup = vim.api.nvim_create_augroup("VimHighlighterPersistence", { clear = true })
    vim.api.nvim_create_autocmd("ColorScheme", { group = augroup, callback = apply_colors })

    -- 2. TỰ ĐỘNG LƯU VÀ PHỤC HỒI (PERSISTENCE)
    local function get_file_key(bufnr)
      bufnr = bufnr or 0
      if not vim.api.nvim_buf_is_valid(bufnr) or vim.bo[bufnr].buftype ~= "" then
        return nil
      end
      local filepath = vim.api.nvim_buf_get_name(bufnr)
      if filepath == "" then
        return nil
      end
      local full_path = vim.fs.normalize(vim.fn.fnamemodify(filepath, ":p"))
      return vim.fn.sha256(full_path)
    end

    local function load_highlight(bufnr)
      bufnr = bufnr or 0
      -- Không nạp nếu buffer đang ở chế độ ẩn
      if vim.b[bufnr].hi_hidden then
        return
      end
      local key = get_file_key(bufnr)
      if not key then
        return
      end
      local hl_file = hl_dir .. "/" .. key .. ".hl"
      if vim.fn.filereadable(hl_file) == 1 then
        vim.cmd("silent! Hi load " .. key)
      end
    end

    local function save_highlight(bufnr)
      bufnr = bufnr or 0
      -- Chặn tự động lưu khi đang ẩn để tránh ghi đè file rỗng
      if vim.b[bufnr].hi_hidden then
        return
      end
      local key = get_file_key(bufnr)
      if not key then
        return
      end
      if vim.api.nvim_buf_is_valid(bufnr) and vim.api.nvim_buf_is_loaded(bufnr) then
        vim.cmd("silent! Hi save " .. key)
      end
    end

    -- 3. HÀM BẬT/TẮT HIGHLIGHT (TOGGLE)
    local function toggle_highlight()
      local bufnr = vim.api.nvim_get_current_buf()
      local key = get_file_key(bufnr)
      if not key then
        return
      end

      if vim.b[bufnr].hi_hidden then
        -- Đang TẮT -> BẬT LẠI
        vim.b[bufnr].hi_hidden = false
        load_highlight(bufnr)
        vim.notify("Highlight: ON", vim.log.levels.INFO)
      else
        -- Đang BẬT -> TẮT TẠM THỜI
        save_highlight(bufnr) -- Lưu trạng thái hiện tại trước khi dọn màn hình
        vim.b[bufnr].hi_hidden = true
        vim.cmd("silent! Hi clear") -- Xóa hiển thị
        vim.notify("Highlight: OFF", vim.log.levels.WARN)
      end
    end

    -- Khôi phục highlight khi mở file
    vim.api.nvim_create_autocmd("BufReadPost", {
      group = augroup,
      callback = function(args)
        load_highlight(args.buf)
      end,
    })

    -- Lưu highlight khi ghi file (:w), chuyển buffer, hoặc thoát Neovim
    vim.api.nvim_create_autocmd({ "BufWritePost", "BufWinLeave", "VimLeavePre" }, {
      group = augroup,
      callback = function(args)
        save_highlight(args.buf)
      end,
    })

    load_highlight(0)

    -- 4. PHÍM BẤM THAO TÁC VÀ CHỌN MÀU
    local map = function(mode, lhs, rhs, desc)
      vim.keymap.set(mode, lhs, rhs, { remap = true, silent = true, desc = desc })
    end

    -- Phím Bật/Tắt Highlight
    vim.keymap.set("n", "<leader>ht", toggle_highlight, { silent = true, desc = "Toggle highlight (Bật/Tắt)" })

    -- Thao tác cơ bản
    map({ "n", "x" }, "<leader>hh", "<Plug>(HiSet)", "Highlight (Auto Color)")
    map({ "n", "x" }, "<leader>hl", "<Plug>(HiSetSL)", "Marker (Auto Color)")
    map({ "n", "x" }, "<leader>hd", "<Plug>(HiErase)", "Erase highlight at cursor")
    map("n", "<leader>hc", "<Plug>(HiClear)", "Clear all highlights")

    -- Điều hướng tới/lui
    map("n", "]h", "<Cmd>Hi><CR>", "Next highlight")
    map("n", "[h", "<Cmd>Hi<<CR>", "Prev highlight")
    map("n", "]H", "<Cmd>Hi }<CR>", "Next highlight")
    map("n", "[H", "<Cmd>Hi {<CR>", "Prev highlight")

    -- CHỌN MÀU: Pattern
    map({ "n", "x" }, "<leader>h1", "1<Plug>(HiSet)", "Highlight Vàng")
    map({ "n", "x" }, "<leader>h2", "2<Plug>(HiSet)", "Highlight Xanh lá")
    map({ "n", "x" }, "<leader>h3", "3<Plug>(HiSet)", "Highlight Xanh dương")
    map({ "n", "x" }, "<leader>h4", "4<Plug>(HiSet)", "Highlight Đỏ")
    map({ "n", "x" }, "<leader>h5", "5<Plug>(HiSet)", "Highlight Tím")

    -- CHỌN MÀU: Marker
    map({ "n", "x" }, "<leader>m1", "80<Plug>(HiSetSL)", "Marker Vàng")
    map({ "n", "x" }, "<leader>m2", "81<Plug>(HiSetSL)", "Marker Xanh lá")
    map({ "n", "x" }, "<leader>m3", "82<Plug>(HiSetSL)", "Marker Xanh dương")
    map({ "n", "x" }, "<leader>m4", "83<Plug>(HiSetSL)", "Marker Đỏ")
    map({ "n", "x" }, "<leader>m5", "84<Plug>(HiSetSL)", "Marker Tím")
  end,
}
