-- Giữ fold thủ công: không để LazyVim đổi foldmethod sang expr
return {
  { "nvim-treesitter/nvim-treesitter", opts = { folds = { enable = false } } },
  { "neovim/nvim-lspconfig", opts = { folds = { enabled = false } } },
}
