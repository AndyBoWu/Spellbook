---
name: equip
description: Manage a project's Spellbook loadout by equipping, listing, repairing, or removing project-local skills. Use when a user asks to install, add, link, equip, load, remove, unequip, list, show, or repair Spellbook skills for the current repository, especially when those skills should be available to OpenAI Codex, Claude Code, and compatible agents through `.agents/skills` and `.claude/skills`.
---

# Equip

## Overview

Equip manages a project's Spellbook loadout: the small set of spells linked into the current repository. Prefer project-local symlinks over global skill installs so agents load only what the project needs.

## Vocabulary

- **spell**: one folder under Spellbook's `skills/`.
- **loadout**: the spells equipped in a project under `.agents/skills/`.
- **bridge**: `.claude/skills` pointing at `.agents/skills` so Claude Code and Codex share the same project-local spells.

## Workflow

Use `scripts/equip.sh` for filesystem changes. It is safer than recreating symlink logic inline because it refuses to overwrite real files or directories.

1. Identify the target project. Use the current git repository root unless the user names another path.
2. Identify the requested spells. Spell names should match folders under `skills/`.
3. Run the script with the matching command:

```bash
skills/equip/scripts/equip.sh install ghactor repocop
skills/equip/scripts/equip.sh list
skills/equip/scripts/equip.sh repair
skills/equip/scripts/equip.sh unequip ghactor
```

If running from outside the Spellbook repository, pass both roots explicitly:

```bash
/path/to/Spellbook/skills/equip/scripts/equip.sh install init2 \
  --project /path/to/project \
  --spellbook-root /path/to/Spellbook
```

## Commands

### install

Equip one or more spells in the project:

```bash
skills/equip/scripts/equip.sh install init2 ghactor
```

This creates `.agents/skills/<spell>` symlinks and, by default, creates `.claude/skills -> ../.agents/skills` when safe.

Use `--dry-run` to preview, and `--force` only when replacing an existing symlink. Never force-replace a real directory or file.

### list

Show the current project loadout:

```bash
skills/equip/scripts/equip.sh list
```

Use this before changing a project that already has agent skill directories.

### repair

Repair broken project-local Spellbook symlinks when the matching spell exists in the current Spellbook checkout:

```bash
skills/equip/scripts/equip.sh repair
```

Also recreate the Claude bridge when it is missing and safe to create.

### unequip

Remove equipped spells from the project:

```bash
skills/equip/scripts/equip.sh unequip repocop
```

This removes only symlinks created as project loadout entries. If a target is a real file or directory, stop and explain that manual review is required.

## Safety Rules

- Prefer project-local `.agents/skills/` over global skill directories.
- Do not copy Spellbook skill folders into projects; link to the source checkout.
- Do not overwrite real files or directories under `.agents/skills` or `.claude/skills`.
- Replace an existing symlink only when it is broken, points to the wrong place and `--force` is present, or the command is `repair`.
- Keep user-facing summaries short: installed, already equipped, skipped, or needs manual review.
