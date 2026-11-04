---
name: read-up
description: Search the user's Obsidian vault for their own notes on a topic. Use when the user says "read up on X", "check my notes on X", or "what do my notes say about X".
argument-hint: [topic]
context: fork
agent: Explore
background: false
---

Search the Obsidian vault at `~/Documents/Obsidian/owaldron vault/Claude` (expand `~` to the home directory) for notes about: $ARGUMENTS

1. Notes are filed in topic subfolders (e.g. `Claude/liboqs Experiments/`), so glob the subfolder names first and start with any that match. Then grep the whole folder for the topic and obvious synonyms, and glob note titles. Skip `.obsidian/`, `.trash/`, and any private folders.
2. Read the 5–10 most relevant notes. Follow [[wikilinks]] one hop where useful.
3. Return a brief: key points, past decisions, open questions, and the path of each source note. Flag anything that looks stale or contradicts a newer note.
