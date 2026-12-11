# owaldron-toolkit

Shell config, scripts, git setup and Claude Code skills for my macOS and Linux machines,
symlinked into place by `install.sh`.

## Install

```sh
git clone <this repo> ~/owaldron-toolkit   # keep this path: the python-venv skill uses it
~/owaldron-toolkit/install.sh
```

Existing files are moved to `~/.toolkit-backups/` first. Safe to re-run.

On a new machine, first install packages (`brew bundle --file packages/Brewfile`, or
`packages/apt.txt` plus uv and nvm), [Oh My Zsh](https://ohmyz.sh), and its
[zsh-autosuggestions](https://github.com/zsh-users/zsh-autosuggestions) and
[zsh-syntax-highlighting](https://github.com/zsh-users/zsh-syntax-highlighting) plugins
in `~/.oh-my-zsh/custom/plugins/`. Then run `gh auth login`.

## Notes

- `bin/` is on `PATH` directly; new scripts need no reinstall. Skills and other dotfiles
  need a `./install.sh` run, and new dotfiles need a `link` line in it.
- `nvim/` is a [LazyVim](https://lazyvim.github.io) config linked to `~/.config/nvim`.
  Plugins install on first launch; `lazy-lock.json` pins their versions, so commit it
  after `:Lazy update` and run `:Lazy restore` on other machines.
- Per-machine settings go in untracked `~/.zshrc.local` and `~/.config/git/config.local`.
  Plain `git config --global` edits the tracked file, so use `--file ~/.config/git/config.local`.
- Deleting a skill leaves a broken link: `rm ~/.claude/skills/<name>`.
