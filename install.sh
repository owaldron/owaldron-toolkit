#!/usr/bin/env bash
# install.sh — symlink owaldron-toolkit into place. Safe to re-run.
# Anything already at a target is moved to ~/.toolkit-backups/<timestamp>/ first.
set -euo pipefail

TOOLKIT="$(cd "$(dirname "$0")" && pwd -P)"
BACKUP="$HOME/.toolkit-backups/$(date +%Y%m%d-%H%M%S)"

# Move a file out of the way, keeping its path under $HOME. Backups can't stay next to
# the original: a copy left in ~/.claude/skills would load as a duplicate skill.
backup() {
  mkdir -p "$(dirname "$BACKUP/${1#"$HOME"/}")"
  mv "$1" "$BACKUP/${1#"$HOME"/}"
  echo "backed up $1"
}

# link <path in repo> <target>
link() {
  local src="$TOOLKIT/$1" dst="$2"
  [ "$(readlink "$dst")" = "$src" ] && return 0      # already linked
  if [ -e "$dst" ] || [ -L "$dst" ]; then backup "$dst"; fi
  mkdir -p "$(dirname "$dst")"
  ln -s "$src" "$dst"
  echo "linked    $dst"
}

link shell/zshrc       ~/.zshrc
link tmux/tmux.conf    ~/.tmux.conf
link git/config        ~/.config/git/config
link git/ignore        ~/.config/git/ignore
link git/hooks         ~/.config/git/hooks
link nvim              ~/.config/nvim
link claude/CLAUDE.md  ~/.claude/CLAUDE.md
for skill in "$TOOLKIT"/claude/skills/*/; do
  link "claude/skills/$(basename "$skill")" ~/.claude/skills/"$(basename "$skill")"
done

# ~/.gitconfig would override ~/.config/git/config
if [ -f ~/.gitconfig ] && [ ! -L ~/.gitconfig ]; then backup ~/.gitconfig; fi

echo "Done."
