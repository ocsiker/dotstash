-- Phím <C-a>/<C-x>/g<C-a>/g<C-x> và việc chọn nhóm theo filetype do extra
-- editor.dial của LazyVim lo; ở đây chỉ thêm các nhóm từ riêng.
return {
  "monaqa/dial.nvim",
  opts = function(_, opts)
    local augend = require("dial.augend")

    local function words(...)
      return augend.constant.new({ elements = { ... }, word = true, cyclic = true })
    end

    -- Nhóm "default" được LazyVim nối thêm vào mọi nhóm khác
    vim.list_extend(opts.groups.default, {
      augend.semver.alias.semver,
      augend.date.alias["%Y-%m-%d"],
      augend.date.alias["%d/%m/%Y"],
      words("yes", "no"),
      words("on", "off"),
    })

    opts.groups.markdown = {
      augend.constant.new({ elements = { "[ ]", "[-]", "[x]" }, word = false, cyclic = true }),
      words("TODO", "DOING", "DONE"),
      words("LOW", "MEDIUM", "HIGH"),
      augend.misc.alias.markdown_header,
    }

    opts.groups.git = {
      words("add", "modify", "delete"),
      words("pending", "staged", "committed"),
    }

    local programming = {
      words("private", "protected", "public"),
      words("left", "right"),
      words("min", "max"),
    }
    opts.groups.programming = vim.list_extend({}, programming)
    for _, name in ipairs({ "lua", "python", "typescript" }) do
      vim.list_extend(opts.groups[name], programming)
    end

    for _, ft in ipairs({ "go", "rust", "java", "c", "cpp" }) do
      opts.dials_by_ft[ft] = "programming"
    end
    opts.dials_by_ft.gitcommit = "git"
    opts.dials_by_ft.gitrebase = "git"
  end,
}
