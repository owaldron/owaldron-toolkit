return {
  "folke/snacks.nvim",
  opts = {
    picker = {
      sources = {
        explorer = {
          hidden = true, -- show dotfiles/dot-directories
          ignored = true, -- show git-ignored files (shown dimmed, like VSCode)
          exclude = { ".git", ".DS_Store" }, -- still hide these, like VSCode's files.exclude
        },
      },
    },
  },
}
