---
name: python-venv
description: >-
  Use the user's `venv` tool (uv-backed virtualenvs under ~/.venvs) for any
  Python environment work: running a Python script or tool, installing
  packages, needing a library that isn't installed, picking an interpreter,
  creating or setting up an environment, running pytest or other Python CLIs,
  or a "ModuleNotFoundError". Use it instead of `python3 -m venv`, a bare
  `pip install`, `pip install --user`, `uv venv` in a random directory, or the
  system/Homebrew python. Covers which env to use, how to call `venv` from
  Claude's non-interactive Bash, and when to create or install versus ask.
---

# Python environments via `venv`

The user manages Python environments with `venv`, a zsh function defined in
`~/owaldron-toolkit/shell/venv.sh`. It keeps uv-created virtualenvs side by side in `~/.venvs`
(or `$VENVS_HOME` if set). Prefer it over every other way of getting a Python
environment, so all of the user's envs stay in one place under one tool.

```
venv list                   List environments (* marks the active one)
venv create <name> [args]   Create an env; extra args go to `uv venv` (e.g. --python 3.12)
venv add <name> <pkg>…      Install packages into an env (wraps `uv pip install --python`)
venv activate [name]        Activate in the current shell
venv deactivate             Deactivate
venv remove [name]          Delete an env (prompts y/N)
```

## Calling it from Claude's Bash tool

Two things differ from the user's terminal:

1. **Source the script first, every time.** Claude's shell snapshot includes
   `venv` but not its `_venv_*` helpers, so `venv list` falsely reports
   "no environments". Start each command with `source ~/owaldron-toolkit/shell/venv.sh &&`.
2. **Activation does not persist between Bash calls.** Don't run
   `venv activate` on its own. Instead, call the env's binaries by absolute
   path:

   ```bash
   ~/.venvs/<name>/bin/python script.py
   ~/.venvs/<name>/bin/pytest tests/
   ```

   If something really needs an activated env (for example, a build that
   shells out to `python`), activate and run in the same command:
   `source ~/owaldron-toolkit/shell/venv.sh && venv activate <name> && make …`.

`venv create` and `venv add` need nothing else:
`source ~/owaldron-toolkit/shell/venv.sh && venv add <name> numpy pandas`. Extra args pass through
to uv, so `venv add <name> -r requirements.txt` and `venv add <name> -e .`
work too.

## Choosing an environment

1. Run `source ~/owaldron-toolkit/shell/venv.sh && venv list` and look for an env that fits the task.
   Names follow `<project>_<purpose>`, e.g. `liboqs_pytest` or `liboqs_cfu`.
   To check what an env has, run
   `uv pip list --python ~/.venvs/<name>/bin/python`.
2. **If an env fits, use it.** If it only lacks a package or two the task
   needs, `venv add` them. Don't add packages to a general-purpose env just
   to dodge a one-off; `jup-env` belongs to the notebook-experiments skill.
3. **If nothing fits, create one** with `venv create <project>_<purpose>`,
   passing `--python 3.12` unless the project needs something else. Then
   `venv add` its requirements. Creating envs is cheap, so a new env beats
   piling unrelated packages into an existing one.
4. Tell the user which env you used, created or installed into, so they can
   `venv activate` it themselves.

**Exception:** if the repo already manages its own environment (a `uv.lock`,
`poetry.lock`, a checked-in `.venv`, or tox/nox config that the docs say to
use), follow the project's tooling. `venv` is for everything else. Also keep
`~/.venvs` paths out of committed files such as CI configs, scripts or docs.
Those must work on other machines.

## Don't

- Don't use `pip install` against system or Homebrew Python, `--user`, or
  `--break-system-packages`.
- Don't create ad-hoc `.venv`/`venv` directories inside project folders.
- Don't run `pip` from inside a `~/.venvs` env. Use `venv add` so installs
  go through uv.
- Don't run `venv remove` unless the user explicitly asks for that env to be
  deleted. It prompts y/N; in non-interactive Bash it reads EOF and cancels.
  When asked, use `echo y | venv remove <name>`.
- When giving the user commands to run themselves, write them the way they
  type them (`venv activate <name>`), without the `source` prefix.
