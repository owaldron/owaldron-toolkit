return {
  "folke/snacks.nvim",
  opts = {
    picker = {
      win = {
        input = {
          keys = {
            ["<c-l>"] = { "focus_preview", mode = { "i", "n" } },
          },
        },
        list = {
          keys = {
            ["<c-l>"] = "focus_preview",
          },
        },
        preview = {
          keys = {
            ["<c-h>"] = "focus_input",
          },
        },
      },
    },
  },
}
