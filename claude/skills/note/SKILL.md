---
name: note
description: Save a note to the user's Obsidian vault. Use when the user says "take a note", "note this", or "save this to Obsidian".
argument-hint: [what to note]
allowed-tools: Read Write Glob Grep
---

Vault: `~/Documents/Obsidian/owaldron vault/` (expand `~` to the home directory for file tools) — write new notes under `Claude/`, in the subfolder that best fits the topic.

Capture $ARGUMENTS, or if empty, the point we just reached in this conversation.

- Folder: glob `Claude/*/` and pick the existing subfolder whose subject matches the note (e.g. `Claude/liboqs Experiments/`). If none fits, create a new one named for the topic in the same style (short, Title-case, e.g. `Claude/Rust Tooling/`) — broad enough that future notes can join it, not named after this one note. Don't nest deeper than one level, and don't write loose notes directly in `Claude/`.

- Filename: `YYYY-MM-DD Short title.md`
- YAML properties: `created`, `source: claude-code`, `project` (current repo name), `tags: [claude]`
- Before writing, grep the vault for 2–3 closely related notes and link them with [[wikilinks]]. Only link notes that exist.
- Make it self-contained: readable in six months without this chat.
- Reply with just the file path.
