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

-- Pass Claude Code's status through to iTerm2. Claude reports its status by
-- setting the terminal title (OSC 0/2: a spinner while working, ✳ when idle) and a
-- progress bar (OSC 9;4). Inside nvim, the :terminal keeps those to itself, so
-- forward the ones that come from a Claude buffer to the real terminal.
do
  local function is_claude_term(buf)
    local cmd = vim.api.nvim_buf_get_name(buf):match("^term://.-//%d+:(.*)$")
    return cmd ~= nil and cmd:find("claude", 1, true) ~= nil
  end

  local function send_to_host_terminal(seq)
    pcall(vim.api.nvim_ui_send, seq)
  end

  -- An empty title hands the tab title back to iTerm2; 9;4;0 hides the progress bar.
  local function reset_host_status()
    send_to_host_terminal("\27]2;\7\27]9;4;0;\7")
  end

  local group = vim.api.nvim_create_augroup("claude_status_to_host", { clear = true })
  vim.api.nvim_create_autocmd("TermRequest", {
    group = group,
    callback = function(ev)
      local seq = ev.data.sequence
      if (seq:match("^\27%][02];") or seq:match("^\27%]9;4;")) and is_claude_term(ev.buf) then
        send_to_host_terminal(seq .. (ev.data.terminator or "\7"))
      end
    end,
  })
  vim.api.nvim_create_autocmd("TermClose", {
    group = group,
    callback = function(ev)
      if is_claude_term(ev.buf) then
        reset_host_status()
      end
    end,
  })
  vim.api.nvim_create_autocmd("VimLeavePre", { group = group, callback = reset_host_status })
end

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

-- LazyVim loads this file on VeryLazy only when nvim starts without file args;
-- with a file (e.g. `nvim .git/COMMIT_EDITMSG`) it loads during startup, before
-- the buffer's filetype is known. So decide only once startup has finished.
local function maybe_auto_layout()
  vim.schedule(function()
    if should_auto_layout() then
      open_workspace()
    end
  end)
end

if vim.v.vim_did_enter == 1 then
  maybe_auto_layout()
else
  vim.api.nvim_create_autocmd("VimEnter", { once = true, callback = maybe_auto_layout })
end
