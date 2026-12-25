return {
  "ocsiker/DrawIt",
  cmd = { "DrawIt", "DIstart", "DIstop", "DInrml", "DIsngl", "DIdbl" },
  keys = { { "<leader>uo", "<cmd>DrawIt toggle<cr>", desc = "Toggle DrawIt" } },
  opts = { mode = "ascii" }, -- "ascii", "single" hoặc "double"
}
