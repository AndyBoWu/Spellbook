# Spellbook 📖

[![spells](https://img.shields.io/badge/spells-4%20shipped-2ea043)](skills/)
[![skill format](https://img.shields.io/badge/skill%20format-agentskills.io-0969da)](https://agentskills.io/specification)
[![Claude Code](https://img.shields.io/badge/Claude%20Code-compatible-6f42c1)](https://www.anthropic.com/claude-code)
[![OpenAI Codex](https://img.shields.io/badge/OpenAI%20Codex-compatible-1f883d)](https://openai.com/codex)
[![license](https://img.shields.io/github/license/AndyBoWu/Spellbook)](LICENSE)
[![last commit](https://img.shields.io/github/last-commit/AndyBoWu/Spellbook/main)](https://github.com/AndyBoWu/Spellbook/commits/main)
[![open issues](https://img.shields.io/github/issues/AndyBoWu/Spellbook)](https://github.com/AndyBoWu/Spellbook/issues)
[![open PRs](https://img.shields.io/github/issues-pr/AndyBoWu/Spellbook)](https://github.com/AndyBoWu/Spellbook/pulls)
[![stars](https://img.shields.io/github/stars/AndyBoWu/Spellbook)](https://github.com/AndyBoWu/Spellbook/stargazers)
[![forks](https://img.shields.io/github/forks/AndyBoWu/Spellbook)](https://github.com/AndyBoWu/Spellbook/network/members)

> A personal grimoire of agent skills.

Each folder under `skills/` is one **spell** — a self-contained reference Claude Code, OpenAI Codex, and other agent runtimes that speak the same skill format can invoke on demand.

## Spells

| Spell | What it does | Status |
|---|---|---|
| [`equip`](skills/equip/) | Manages project-local Spellbook skills so Claude Code, OpenAI Codex, and compatible agents share the same spell loadout | Shipped |
| [`init2`](skills/init2/) | Generates **both** `CLAUDE.md` and `AGENTS.md` from one codebase scan — for repos used with Claude Code *and* OpenAI Codex | Shipped |
| [`ghactor`](skills/ghactor/) | Generates GitHub Actions workflows with security and efficiency best practices baked in | Shipped |
| [`repocop`](skills/repocop/) | Scans a repo for secrets, code quality, missing docs, and compliance issues before going public | Shipped |
| `playbook` | Authors playbooks for AI agents — operational procedures with triggers, diagnostic steps, recovery, rollback | TO-DO |
| `repome` | Opinionated README author — minimalist layout, real badges only, no vanity metrics | TO-DO |

## Install

### Recommended: project-local symlinks

Keep one local Spellbook checkout, then equip only the spells each project needs into that project's `.agents/skills/` directory. This creates project-local symlinks, keeps agent context focused, and avoids unrelated global skills being loaded by accident.

```bash
git clone https://github.com/AndyBoWu/Spellbook.git ~/Repos/Spellbook

cd /path/to/your/project
~/Repos/Spellbook/skills/equip/scripts/equip.sh install equip init2 --project .
```

Swap `init2` for any spell name from the table above. Add more spells the same way:

```bash
~/Repos/Spellbook/skills/equip/scripts/equip.sh install ghactor repocop --project .
```

`equip` creates `.agents/skills/<spell>` symlinks and, when safe, points the project-local Claude skills directory at the same `.agents/skills/` directory:

```
.claude/skills -> ../.agents/skills
```

Now Claude Code, OpenAI Codex, and other agents can share the same project-local spell set.

### Optional: Claude Code plugin

```
/plugin marketplace add AndyBoWu/Spellbook
/plugin install init2@spellbook
```

Use the plugin route when you want Claude Code's marketplace flow. Use project-local symlinks when you want the same spell set to work across multiple agent runtimes.

## Use

In Claude Code, invoke explicitly by namespace:

```
/spellbook:init2
```

…or just ask the agent in natural language — Claude will match the request to the installed skill:

```
> init2 this repo
> equip this repo with ghactor and repocop
> audit this repo before I make it public
> generate a GitHub Actions workflow for Node CI
```

## Add a new spell

```
skills/<spell-name>/
  SKILL.md       # required — YAML frontmatter + instructions
  TESTING.md     # recommended — TDD methodology, metrics, reproducible prompts
  ...            # supporting files only if needed
```

See [agentskills.io/specification](https://agentskills.io/specification) for the SKILL.md frontmatter spec.

Skills here are gated on **paired subagent runs** (baseline without the skill, then with). See [`skills/init2/TESTING.md`](skills/init2/TESTING.md) for the template. No skill edit lands without a failing test first.

## License

MIT © Andy Wu
