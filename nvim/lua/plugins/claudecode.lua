return {
  "snirt/claudecode.nvim",
  dependencies = { "folke/snacks.nvim" },
  config = true,
  opts = {
    terminal = {
      split_side = "right",
      split_width_percentage = 0.5, -- right half of the screen (see open_workspace in autocmds.lua)
      tabs = {
        enabled = true,
        mouse_enabled = true, -- click tabs to switch, [x] to close, [+] to add
        keymaps = {
          next_tab = "<A-]>",
          prev_tab = "<A-[>",
          close_tab = "<A-w>",
          new_tab = "<A-n>",
        },
      },
    },
  },
  keys = {
    { "<leader>a", nil, desc = "AI/Claude Code" },
    { "<leader>ac", "<cmd>ClaudeCode<cr>", desc = "Toggle Claude" },
    { "<leader>an", "<cmd>ClaudeCodeNew<cr>", desc = "New Claude session" },
    { "<leader>al", "<cmd>ClaudeCodeSessions<cr>", desc = "List Claude sessions" },
    { "<leader>ax", "<cmd>ClaudeCodeCloseSession<cr>", desc = "Close Claude session" },
    { "<leader>af", "<cmd>ClaudeCodeFocus<cr>", desc = "Focus Claude" },
    { "<leader>ar", "<cmd>ClaudeCode --resume<cr>", desc = "Resume Claude" },
    { "<leader>as", "<cmd>ClaudeCodeSend<cr>", mode = "v", desc = "Send to Claude" },
  },
}
