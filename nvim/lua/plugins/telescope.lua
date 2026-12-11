return {
  "nvim-telescope/telescope.nvim",
  opts = {
    defaults = {
      -- grep (<leader>/) also searches dotfiles
      vimgrep_arguments = {
        "rg",
        "--color=never",
        "--no-heading",
        "--with-filename",
        "--line-number",
        "--column",
        "--smart-case",
        "--hidden",
      },
      -- but skip the .git folder itself
      file_ignore_patterns = { "%.git/", "%.DS_Store" },
    },
    pickers = {
      find_files = {
        hidden = true,
        -- no_ignore = true,  -- uncomment to also include git-ignored files
      },
    },
  },
}
