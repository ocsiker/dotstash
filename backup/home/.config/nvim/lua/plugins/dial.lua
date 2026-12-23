return {
  "monaqa/dial.nvim",

  event = "VeryLazy",

  keys = {
    -- Increment
    {
      "<C-a>",
      function()
        require("dial.map").manipulate("increment", "normal", vim.g.dial_augends or "default")
      end,
      mode = "n",
      desc = "Dial increment",
    },

    {
      "<C-a>",
      function()
        require("dial.map").manipulate("increment", "visual", vim.g.dial_augends or "default")
      end,
      mode = "v",
      desc = "Dial increment selection",
    },

    -- Decrement
    {
      "<C-x>",
      function()
        require("dial.map").manipulate("decrement", "normal", vim.g.dial_augends or "default")
      end,
      mode = "n",
      desc = "Dial decrement",
    },

    {
      "<C-x>",
      function()
        require("dial.map").manipulate("decrement", "visual", vim.g.dial_augends or "default")
      end,
      mode = "v",
      desc = "Dial decrement selection",
    },

    -- g<C-a>
    {
      "g<C-a>",
      function()
        require("dial.map").manipulate("increment", "gnormal", vim.g.dial_augends or "default")
      end,
      mode = "n",
      desc = "Dial increment g",
    },

    {
      "g<C-x>",
      function()
        require("dial.map").manipulate("decrement", "gnormal", vim.g.dial_augends or "default")
      end,
      mode = "n",
      desc = "Dial decrement g",
    },
  },

  config = function()
    local augend = require("dial.augend")
    local config = require("dial.config")

    ------------------------------------------------------------------
    -- Augend groups
    ------------------------------------------------------------------

    config.augends:register_group({

      --------------------------------------------------------------
      -- Default
      --------------------------------------------------------------
      default = {

        augend.integer.alias.decimal,

        augend.integer.alias.hex,

        augend.constant.alias.bool,

        augend.semver.alias.semver,

        augend.date.alias["%Y/%m/%d"],

        augend.constant.new({
          elements = {
            "yes",
            "no",
          },
          word = true,
          cyclic = true,
        }),

        augend.constant.new({
          elements = {
            "on",
            "off",
          },
          word = true,
          cyclic = true,
        }),
      },

      --------------------------------------------------------------
      -- Markdown
      --------------------------------------------------------------
      markdown = {

        -- 1 2 3
        augend.integer.alias.decimal,

        -- checkbox
        augend.constant.new({
          elements = {
            "[ ]",
            "[-]",
            "[x]",
          },
          word = false,
          cyclic = true,
        }),

        -- TODO workflow
        augend.constant.new({
          elements = {
            "TODO",
            "DOING",
            "DONE",
          },
          word = true,
          cyclic = true,
        }),

        -- priority
        augend.constant.new({
          elements = {
            "LOW",
            "MEDIUM",
            "HIGH",
          },
          word = true,
          cyclic = true,
        }),
      },

      --------------------------------------------------------------
      -- Programming
      --------------------------------------------------------------
      programming = {

        augend.integer.alias.decimal,

        augend.integer.alias.hex,

        augend.constant.alias.bool,

        augend.constant.new({
          elements = {
            "private",
            "protected",
            "public",
          },
          word = true,
          cyclic = true,
        }),

        augend.constant.new({
          elements = {
            "left",
            "right",
          },
          word = true,
          cyclic = true,
        }),

        augend.constant.new({
          elements = {
            "min",
            "max",
          },
          word = true,
          cyclic = true,
        }),
      },

      --------------------------------------------------------------
      -- Git
      --------------------------------------------------------------
      git = {

        augend.integer.alias.decimal,

        augend.constant.new({
          elements = {
            "add",
            "modify",
            "delete",
          },
          word = true,
          cyclic = true,
        }),

        augend.constant.new({
          elements = {
            "pending",
            "staged",
            "committed",
          },
          word = true,
          cyclic = true,
        }),
      },

      --------------------------------------------------------------
      -- Semantic version
      --------------------------------------------------------------
      version = {

        augend.semver.alias.semver,
      },

      --------------------------------------------------------------
      -- Date
      --------------------------------------------------------------
      date = {

        augend.date.alias["%Y-%m-%d"],

        augend.date.alias["%Y/%m/%d"],

        augend.date.alias["%d/%m/%Y"],
      },
    })

    ------------------------------------------------------------------
    -- Filetype routing
    ------------------------------------------------------------------

    vim.api.nvim_create_autocmd("FileType", {

      pattern = "*",

      callback = function()
        vim.g.dial_augends = "default"
      end,
    })

    vim.api.nvim_create_autocmd("FileType", {

      pattern = {
        "markdown",
        "md",
      },

      callback = function()
        vim.g.dial_augends = "markdown"
      end,
    })

    vim.api.nvim_create_autocmd("FileType", {

      pattern = {
        "lua",
        "python",
        "javascript",
        "typescript",
        "typescriptreact",
        "javascriptreact",
        "go",
        "rust",
        "java",
        "c",
        "cpp",
      },

      callback = function()
        vim.g.dial_augends = "programming"
      end,
    })

    ------------------------------------------------------------------
    -- Git files
    ------------------------------------------------------------------

    vim.api.nvim_create_autocmd({
      "BufEnter",
      "BufRead",
    }, {

      pattern = {
        "COMMIT_EDITMSG",
        "git-rebase-todo",
      },

      callback = function()
        vim.g.dial_augends = "git"
      end,
    })
  end,
}
