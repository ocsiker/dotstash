-- Debug Lua đang chạy trong Neovim; phần debug chung do extra dap.core lo
return {
  "mfussenegger/nvim-dap",
  dependencies = { "jbyuki/one-small-step-for-vimkind" },
  keys = {
    {
      "<leader>dL",
      function()
        require("osv").launch({ port = 8086 })
      end,
      desc = "Launch Lua Debug Server (osv)",
    },
    {
      "<leader>df",
      function()
        local widgets = require("dap.ui.widgets")
        widgets.centered_float(widgets.frames)
      end,
      desc = "Frames",
    },
  },
  opts = function()
    local dap = require("dap")
    dap.adapters.nlua = function(callback, config)
      callback({ type = "server", host = config.host or "127.0.0.1", port = config.port or 8086 })
    end
    dap.configurations.lua = {
      {
        type = "nlua",
        request = "attach",
        name = "Attach to running Neovim instance",
      },
    }
  end,
}
