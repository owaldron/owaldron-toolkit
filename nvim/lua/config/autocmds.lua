-- Autocmds are automatically loaded on the VeryLazy event
-- Default autocmds that are always set: https://github.com/LazyVim/LazyVim/blob/main/lua/lazyvim/config/autocmds.lua
--
-- Add any additional autocmds here
-- with `vim.api.nvim_create_autocmd`
--
-- Or remove existing autocmds by their group name (which is prefixed with `lazyvim_` for the defaults)
-- e.g. vim.api.nvim_del_augroup_by_name("lazyvim_wrap_spell")

vim.api.nvim_create_autocmd("BufReadCmd", {
  pattern = "*.pdf",
  callback = function()
    local filepath = vim.api.nvim_buf_get_name(0)
    vim.fn.jobstart({ "open", "-a", "Preview", filepath }, { detach = true })
    vim.cmd("b# | bd! #")
  end,
})

-- Workspace layout: editor on the left, Claude Code (top) + shell (bottom) on the right.
-- The top-right window is the claudecode.nvim terminal, so <leader>as etc. work.
-- Runs automatically on startup; <leader>wl rebuilds it on demand.
local function open_workspace()
  local editor_win = vim.api.nvim_get_current_win()

  -- Open (or show) the plugin's Claude terminal as a full-height right split.
  require("lazy").load({ plugins = { "claudecode.nvim" } })
  local term = require("claudecode.terminal")
  term.open()
  local claude_win = vim.fn.bufwinid(term.get_active_terminal_bufnr() or -1)
  if claude_win == -1 then
    return
  end

  -- Add a shell below Claude, unless this tab already has one.
  local has_shell = false
  for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
    local buf = vim.api.nvim_win_get_buf(win)
    if win ~= claude_win and vim.bo[buf].buftype == "terminal" and vim.api.nvim_win_get_config(win).relative == "" then
      has_shell = true
    end
  end
  if not has_shell then
    vim.api.nvim_set_current_win(claude_win)
    vim.cmd("belowright split")
    vim.cmd.terminal()
  end

  vim.api.nvim_set_current_win(editor_win)
  vim.cmd.stopinsert()
end

vim.keymap.set("n", "<leader>wl", open_workspace, { desc = "Workspace layout (editor | claude / shell)" })

-- Skip the auto-layout for headless runs, diffs, and git commit/rebase editors.
local function should_auto_layout()
  if #vim.api.nvim_list_uis() == 0 or vim.o.diff then
    return false
  end
  local ft = vim.bo.filetype
  if ft == "gitcommit" or ft == "gitrebase" then
    return false
  end
  return vim.bo.buftype == "" or ft == "snacks_dashboard"
end

-- This file loads on VeryLazy (after VimEnter), so just run it now.
if should_auto_layout() then
  vim.schedule(open_workspace)
end
