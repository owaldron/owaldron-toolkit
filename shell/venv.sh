# venv — manage uv-created virtualenvs under ~/.venvs
#
# This is a *sourced* shell function, not an executable, because `activate` has to
# modify the current shell; a subprocess never could. shell/zshrc sources it.
#
# Usage:
#   venv activate [name]        Activate an env in this shell (fzf picker if name omitted)
#   venv create  <name> [args]  Create a new env; extra args pass to `uv venv` (e.g. --python 3.12)
#   venv add     <name> <pkg>…  Install packages into an existing env
#   venv list                   List environments (marks the active one with *)
#   venv remove  [name]         Delete an env (fzf picker if name omitted)
#   venv deactivate             Deactivate the current env
#   venv help                   Show this help
#
# Environment directory defaults to ~/.venvs; override with VENVS_HOME.

_venv_names() {
  local venvs="${VENVS_HOME:-$HOME/.venvs}" d
  [ -d "$venvs" ] || return 0
  for d in "$venvs"/*/; do
    [ -f "${d}bin/activate" ] || continue
    d="${d%/}"
    printf '%s\n' "${d##*/}"
  done
}

_venv_pick() {
  command -v fzf >/dev/null 2>&1 || return 1
  _venv_names | fzf --height 40% --reverse --prompt="${1:-env> }"
}

_venv_help() {
  cat >&2 <<'EOF'
venv — manage uv virtualenvs under ~/.venvs

  venv activate [name]        Activate an env in this shell (fzf picker if name omitted)
  venv create  <name> [args]  Create a new env; extra args pass to `uv venv` (e.g. --python 3.12)
  venv add     <name> <pkg>…  Install packages into an existing env
  venv list                   List environments (marks the active one with *)
  venv remove  [name]         Delete an env (fzf picker if name omitted)
  venv deactivate             Deactivate the current env

Set VENVS_HOME to use a directory other than ~/.venvs.
EOF
}

venv() {
  local venvs="${VENVS_HOME:-$HOME/.venvs}"
  local cmd="${1:-help}"
  [ $# -gt 0 ] && shift

  case "$cmd" in
    activate|a)
      local name="${1:-}"
      [ -z "$name" ] && name="$(_venv_pick 'activate> ')"
      [ -z "$name" ] && { echo "venv: no environment specified" >&2; return 1; }
      if [ ! -f "$venvs/$name/bin/activate" ]; then
        echo "venv: no environment '$name' in $venvs" >&2; return 1
      fi
      # Drop any currently-active env so PATH doesn't accumulate stale entries.
      command -v deactivate >/dev/null 2>&1 && deactivate
      source "$venvs/$name/bin/activate"
      ;;

    create|new|c)
      local name="${1:-}"; [ -n "$name" ] && shift
      [ -z "$name" ] && { echo "usage: venv create <name> [uv venv args…]" >&2; return 1; }
      case "$name" in */*|.|..) echo "venv: invalid name '$name'" >&2; return 1;; esac
      if [ -e "$venvs/$name" ]; then
        echo "venv: '$name' already exists at $venvs/$name" >&2; return 1
      fi
      mkdir -p "$venvs" || return 1
      # Extra args (e.g. --python 3.12, --seed) go to uv; path comes last.
      uv venv "$@" "$venvs/$name" || return 1
      echo "venv: created '$name' — activate with: venv activate $name"
      ;;

    add|install|i)
      local name="${1:-}"; [ -n "$name" ] && shift
      [ -z "$name" ] && { echo "usage: venv add <name> <package>…" >&2; return 1; }
      if [ ! -f "$venvs/$name/bin/activate" ]; then
        echo "venv: no environment '$name' in $venvs" >&2; return 1
      fi
      [ $# -eq 0 ] && { echo "venv: no packages given" >&2; return 1; }
      uv pip install --python "$venvs/$name/bin/python" "$@"
      ;;

    list|ls|l)
      local n active="${VIRTUAL_ENV:-}" found=0
      while IFS= read -r n; do
        found=1
        if [ "$active" = "$venvs/$n" ]; then printf '* %s\n' "$n"; else printf '  %s\n' "$n"; fi
      done < <(_venv_names)
      if [ "$found" -eq 0 ]; then echo "venv: no environments in $venvs" >&2; return 1; fi
      ;;

    remove|rm|delete)
      local name="${1:-}"
      [ -z "$name" ] && name="$(_venv_pick 'remove> ')"
      [ -z "$name" ] && { echo "usage: venv remove <name>" >&2; return 1; }
      if [ ! -d "$venvs/$name" ]; then
        echo "venv: no environment '$name' in $venvs" >&2; return 1
      fi
      printf "venv: delete %s? [y/N] " "$venvs/$name"
      local reply; read -r reply
      case "$reply" in
        y|Y|yes|YES)
          [ "${VIRTUAL_ENV:-}" = "$venvs/$name" ] && command -v deactivate >/dev/null 2>&1 && deactivate
          rm -rf "$venvs/$name" && echo "venv: removed '$name'"
          ;;
        *) echo "venv: cancelled" >&2 ;;
      esac
      ;;

    deactivate|off)
      if command -v deactivate >/dev/null 2>&1; then deactivate
      else echo "venv: no active environment" >&2; fi
      ;;

    help|-h|--help) _venv_help ;;
    *) echo "venv: unknown command '$cmd'" >&2; _venv_help; return 1 ;;
  esac
}

# Tab-completion for zsh: subcommands, then env names where it makes sense.
if [ -n "${ZSH_VERSION:-}" ]; then
  _venv() {
    if (( CURRENT == 2 )); then
      compadd activate create add list remove deactivate help
    elif (( CURRENT == 3 )); then
      case "${words[2]}" in
        activate|a|add|install|i|remove|rm|delete) compadd $(_venv_names) ;;
      esac
    fi
  }
  # Only when compinit has run; otherwise compdef dies fatally and aborts the source.
  if (( ${+_comps} )); then compdef _venv venv; fi
fi
