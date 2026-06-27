# repocop

Scan a repo for secrets, quality issues, missing docs, and compliance problems before going public.

## Claude Code

```bash
# Install the plugin
/plugin install repocop@spellbook

# Ask the agent to scan
Scan this repository for public readiness issues
```

## CLI

### Prerequisites

- Bash 4.0+ plus `grep`, `find`, `file`, `wc`, `du`, and `stat`.
- Linux usually includes a new enough Bash.
- macOS ships `/bin/bash` 3.2. Install Homebrew Bash and invoke it directly, or put the Homebrew `bin` directory before `/bin` in `PATH`.

```bash
# Scan a repository
./skills/repocop/scripts/run_scan.sh /path/to/repo

# Save report to file
./skills/repocop/scripts/run_scan.sh /path/to/repo > report.md

# macOS with Homebrew Bash
brew install bash
"$(brew --prefix)/bin/bash" ./skills/repocop/scripts/run_scan.sh /path/to/repo
```

## GitHub Actions

```yaml
# Replace the placeholder ref with the exact Spellbook commit SHA you reviewed.
- uses: AndyBoWu/Spellbook/skills/repocop@0123456789abcdef0123456789abcdef01234567 # v0.1.0
  id: scan
  with:
    repo_path: "."
    fail_on_status: "NOT_READY"
```

By default, the action fails when the scan status is `NOT_READY`. Set `fail_on_status` to `NOT_READY,NEEDS_WORK` to fail on both blocking and high-priority findings, or to `none` to only publish outputs and the step summary.

**Inputs:**

| Input | Required | Default | Description |
|-------|----------|---------|-------------|
| `repo_path` | No | `.` | Path to the repository to scan |
| `fail_on_status` | No | `NOT_READY` | Comma- or space-separated statuses that fail the action. Use `none` or an empty value to only report status |

**Outputs:**

| Output | Description |
|--------|-------------|
| `status` | Overall scan status: `READY`, `NEEDS_WORK`, or `NOT_READY` |
| `report` | Path to the generated Markdown report |

## Full Specification

See [SKILL.md](SKILL.md) for the complete AI agent specification.
