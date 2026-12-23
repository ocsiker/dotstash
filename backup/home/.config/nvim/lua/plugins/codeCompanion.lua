return {
  {
    "olimorris/codecompanion.nvim",
    cmd = { "CodeCompanion", "CodeCompanionChat", "CodeCompanionActions", "CodeCompanionCmd" },
    keys = {
      { "<leader>aa", "<cmd>CodeCompanionChat Toggle<cr>", mode = { "n", "x" }, desc = "Toggle Chat (CodeCompanion)" },
      { "<leader>as", "<cmd>CodeCompanionChat Add<cr>", mode = "x", desc = "Add Selection to Chat" },
      { "<leader>ai", ":CodeCompanion ", mode = { "n", "x" }, desc = "Inline Prompt" },
      { "<leader>ac", "<cmd>CodeCompanionActions<cr>", mode = { "n", "x" }, desc = "Actions" },
    },
    opts = {
      adapters = {
        http = {
          anthropic = function()
            return require("codecompanion.adapters").extend("anthropic", {
              url = "https://api.mwapi.dev/v1/messages",
              env = {
                api_key = function()
                  return require("user.secrets").get("MWAPI_API_KEY")
                end,
              },
              schema = {
                model = {
                  default = "claude-sonnet-5",
                  choices = { "claude-sonnet-5", "claude-opus-5" },
                },
              },
            })
          end,
          -- Meta, chạy qua API tương thích OpenAI
          meta = function()
            return require("codecompanion.adapters").extend("openai_compatible", {
              env = {
                url = "https://api.meta.ai",
                api_key = function()
                  return require("user.secrets").get("MODEL_API_KEY")
                end,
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
          end,
          opts = {
            show_model_choices = false,
          },
        },
      },
      interactions = {
        chat = { adapter = "anthropic" },
        inline = { adapter = "anthropic" },
      },
    },
  },
  {
    "folke/which-key.nvim",
    optional = true,
    opts = { spec = { { "<leader>a", group = "ai/asciidoc", mode = { "n", "x" } } } },
  },
}
