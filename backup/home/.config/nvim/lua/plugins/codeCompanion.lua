return {
  {
    "olimorris/codecompanion.nvim",
    opts = function(_, opts)
      local anthropic = function()
        return require("codecompanion.adapters").extend("anthropic", {
          url = "https://api.mwapi.dev/v1/messages",
          env = {
            api_key = "ANTHROPIC_AUTH_TOKEN",
          },
          schema = {
            model = {
              default = "claude-sonnet-5",
              -- default = "claude-opus-5",
              choices = { "claude-opus-5" },
            },
          },
        })
      end

      -- Thêm adapter Meta, chạy qua OpenAI-compatible API
      local meta = function()
        return require("codecompanion.adapters").extend("openai_compatible", {
          env = {
            url = "https://api.meta.ai",
            api_key = "MODEL_API_KEY",
            chat_url = "/v1/chat/completions",
            models_endpoint = "/v1/models",
          },
          schema = {
            model = {
              default = "muse-spark-1.3",
              choices = { "muse-spark-1.3", "muse-wonder-1.0" },
            },
          },
        })
      end

      opts.adapters = opts.adapters or {}
      opts.adapters.http = opts.adapters.http or {}
      opts.adapters.http.anthropic = anthropic
      opts.adapters.http.opts = vim.tbl_extend("force", opts.adapters.http.opts or {}, {
        show_model_choices = false,
      })

      opts.strategies = opts.strategies or {}
      opts.strategies.chat = { adapter = "anthropic" }
      opts.strategies.inline = { adapter = "anthropic" }

      opts.opts = vim.tbl_extend("force", opts.opts or {}, { log_level = "DEBUG" })
      return opts
    end,
  },
}
