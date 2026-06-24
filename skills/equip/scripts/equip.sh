#!/usr/bin/env bash
# equip.sh - manage project-local Spellbook skill symlinks.

set -euo pipefail

usage() {
  printf '%s\n' \
    "Usage:" \
    "  equip.sh install <spell...> [--project PATH] [--spellbook-root PATH] [--no-bridge-claude] [--dry-run] [--force]" \
    "  equip.sh list [--project PATH]" \
    "  equip.sh repair [--project PATH] [--spellbook-root PATH] [--no-bridge-claude] [--dry-run]" \
    "  equip.sh unequip <spell...> [--project PATH] [--dry-run]" \
    "" \
    "Commands:" \
    "  install   Link selected Spellbook skills into .agents/skills." \
    "  list      Show the current project loadout." \
    "  repair    Recreate broken loadout links when the spell exists in Spellbook." \
    "  unequip   Remove selected loadout symlinks."
}

log() {
  printf '%s\n' "$*"
}

die() {
  printf 'Error: %s\n' "$*" >&2
  exit 1
}

abs_existing_dir() {
  local path="$1"
  [[ -d "$path" ]] || die "directory not found: $path"
  (cd "$path" && pwd -P)
}

resolve_script_path() {
  local source="$1"
  local dir
  while [[ -L "$source" ]]; do
    dir="$(cd -P "$(dirname "$source")" && pwd)"
    source="$(readlink "$source")"
    [[ "$source" = /* ]] || source="$dir/$source"
  done
  dir="$(cd -P "$(dirname "$source")" && pwd)"
  printf '%s/%s\n' "$dir" "$(basename "$source")"
}

default_project_root() {
  if git rev-parse --show-toplevel >/dev/null 2>&1; then
    git rev-parse --show-toplevel
  else
    pwd -P
  fi
}

infer_spellbook_root() {
  local script_path script_dir skill_dir root
  script_path="$(resolve_script_path "$0")"
  script_dir="$(cd -P "$(dirname "$script_path")" && pwd)"
  skill_dir="$(cd -P "$script_dir/.." && pwd)"
  root="$(cd -P "$skill_dir/../.." && pwd)"
  if [[ -d "$root/skills/equip" ]]; then
    printf '%s\n' "$root"
    return 0
  fi
  return 1
}

run_cmd() {
  if [[ "$DRY_RUN" -eq 1 ]]; then
    printf 'DRY-RUN:'
    printf ' %q' "$@"
    printf '\n'
  else
    "$@"
  fi
}

validate_spell_name() {
  local spell="$1"
  [[ "$spell" =~ ^[a-z0-9][a-z0-9-]*$ ]] || die "invalid spell name: $spell"
}

ensure_spell_exists() {
  local spell="$1"
  [[ -f "$SPELLBOOK_ROOT/skills/$spell/SKILL.md" ]] || die "unknown Spellbook spell: $spell"
}

link_points_to() {
  local link="$1"
  local expected="$2"
  local resolved_link resolved_expected
  [[ -L "$link" ]] || return 1
  resolved_expected="$(cd "$expected" && pwd -P)"
  if [[ -e "$link" ]]; then
    resolved_link="$(cd "$link" && pwd -P)"
    [[ "$resolved_link" == "$resolved_expected" ]]
  else
    return 1
  fi
}

relative_from_agents_to_spell() {
  local source="$1"
  local agents_dir="$2"
  if command -v python3 >/dev/null 2>&1; then
    python3 - "$source" "$agents_dir" <<'PY'
import os
import sys
print(os.path.relpath(sys.argv[1], sys.argv[2]))
PY
  else
    printf '%s\n' "$source"
  fi
}

bridge_claude() {
  [[ "$BRIDGE_CLAUDE" -eq 1 ]] || return 0

  local claude_dir="$PROJECT_ROOT/.claude"
  local claude_skills="$claude_dir/skills"
  local expected="$PROJECT_ROOT/.agents/skills"

  if [[ -e "$claude_skills" || -L "$claude_skills" ]]; then
    if link_points_to "$claude_skills" "$expected"; then
      log "OK: Claude bridge already points to .agents/skills"
      return 0
    fi
    if [[ -L "$claude_skills" ]]; then
      log "WARN: .claude/skills exists but points elsewhere; use manual review before replacing it"
      return 0
    fi
    log "WARN: .claude/skills is not a symlink; use manual review before changing it"
    return 0
  fi

  run_cmd mkdir -p "$claude_dir"
  run_cmd ln -s ../.agents/skills "$claude_skills"
  log "OK: created Claude bridge .claude/skills -> ../.agents/skills"
}

install_spell() {
  local spell="$1"
  local source="$SPELLBOOK_ROOT/skills/$spell"
  local dest="$AGENTS_DIR/$spell"
  local rel_source

  validate_spell_name "$spell"
  ensure_spell_exists "$spell"

  if [[ -e "$dest" || -L "$dest" ]]; then
    if link_points_to "$dest" "$source"; then
      log "OK: $spell already equipped"
      return 0
    fi
    if [[ -L "$dest" ]]; then
      if [[ "$FORCE" -eq 1 ]]; then
        run_cmd rm "$dest"
      else
        log "SKIP: $spell has an existing symlink; rerun with --force to replace it"
        return 0
      fi
    else
      log "SKIP: $spell exists but is not a symlink; manual review required"
      return 0
    fi
  fi

  rel_source="$(relative_from_agents_to_spell "$source" "$AGENTS_DIR")"
  run_cmd ln -s "$rel_source" "$dest"
  log "OK: equipped $spell"
}

list_loadout() {
  if [[ ! -d "$AGENTS_DIR" ]]; then
    log "No project loadout found: .agents/skills does not exist"
    return 0
  fi

  local found=0
  local entry target state name
  for entry in "$AGENTS_DIR"/*; do
    [[ -e "$entry" || -L "$entry" ]] || continue
    found=1
    name="$(basename "$entry")"
    if [[ -L "$entry" ]]; then
      target="$(readlink "$entry")"
      if [[ -e "$entry" ]]; then
        state="ok"
      else
        state="broken"
      fi
      log "$name -> $target [$state]"
    else
      log "$name [not a symlink]"
    fi
  done

  [[ "$found" -eq 1 ]] || log "Project loadout is empty"
}

repair_loadout() {
  if [[ ! -d "$AGENTS_DIR" ]]; then
    log "No project loadout found; creating .agents/skills"
    run_cmd mkdir -p "$AGENTS_DIR"
    bridge_claude
    return 0
  fi

  local entry spell source
  for entry in "$AGENTS_DIR"/*; do
    [[ -e "$entry" || -L "$entry" ]] || continue
    spell="$(basename "$entry")"
    validate_spell_name "$spell"
    source="$SPELLBOOK_ROOT/skills/$spell"

    if [[ ! -f "$source/SKILL.md" ]]; then
      log "SKIP: $spell has no matching Spellbook source"
      continue
    fi

    if link_points_to "$entry" "$source"; then
      log "OK: $spell link is healthy"
      continue
    fi

    if [[ -L "$entry" ]]; then
      run_cmd rm "$entry"
      install_spell "$spell"
    else
      log "SKIP: $spell exists but is not a symlink; manual review required"
    fi
  done

  bridge_claude
}

unequip_spell() {
  local spell="$1"
  local dest="$AGENTS_DIR/$spell"
  validate_spell_name "$spell"

  if [[ ! -e "$dest" && ! -L "$dest" ]]; then
    log "OK: $spell is not equipped"
    return 0
  fi

  if [[ -L "$dest" ]]; then
    run_cmd rm "$dest"
    log "OK: unequipped $spell"
  else
    log "SKIP: $spell exists but is not a symlink; manual review required"
  fi
}

COMMAND="${1:-}"
[[ -n "$COMMAND" ]] || { usage; exit 2; }
shift || true

if [[ "$COMMAND" == "help" || "$COMMAND" == "-h" || "$COMMAND" == "--help" ]]; then
  usage
  exit 0
fi

PROJECT_ROOT=""
SPELLBOOK_ROOT=""
NEEDS_SPELLBOOK=0
BRIDGE_CLAUDE=1
DRY_RUN=0
FORCE=0
SPELLS=()

while [[ $# -gt 0 ]]; do
  case "$1" in
    --project)
      [[ $# -ge 2 ]] || die "--project requires a path"
      PROJECT_ROOT="$2"
      shift 2
      ;;
    --spellbook-root)
      [[ $# -ge 2 ]] || die "--spellbook-root requires a path"
      SPELLBOOK_ROOT="$2"
      shift 2
      ;;
    --no-bridge-claude)
      BRIDGE_CLAUDE=0
      shift
      ;;
    --dry-run)
      DRY_RUN=1
      shift
      ;;
    --force)
      FORCE=1
      shift
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    --)
      shift
      while [[ $# -gt 0 ]]; do
        SPELLS+=("$1")
        shift
      done
      ;;
    -*)
      die "unknown option: $1"
      ;;
    *)
      SPELLS+=("$1")
      shift
      ;;
  esac
done

case "$COMMAND" in
  install|equip|add|link|repair)
    NEEDS_SPELLBOOK=1
    ;;
  list|loadout|unequip|remove|rm)
    ;;
  *)
    usage
    die "unknown command: $COMMAND"
    ;;
esac

if [[ -z "$PROJECT_ROOT" ]]; then
  PROJECT_ROOT="$(default_project_root)"
else
  PROJECT_ROOT="$(abs_existing_dir "$PROJECT_ROOT")"
fi

if [[ -n "$SPELLBOOK_ROOT" ]]; then
  SPELLBOOK_ROOT="$(abs_existing_dir "$SPELLBOOK_ROOT")"
fi

if [[ "$NEEDS_SPELLBOOK" -eq 1 && -z "$SPELLBOOK_ROOT" ]]; then
  SPELLBOOK_ROOT="$(infer_spellbook_root)" || die "could not infer Spellbook root; pass --spellbook-root"
fi

if [[ -n "$SPELLBOOK_ROOT" ]]; then
  [[ -d "$SPELLBOOK_ROOT/skills" ]] || die "not a Spellbook root: $SPELLBOOK_ROOT"
fi

AGENTS_DIR="$PROJECT_ROOT/.agents/skills"

case "$COMMAND" in
  install|equip|add|link)
    [[ "${#SPELLS[@]}" -gt 0 ]] || die "install requires at least one spell"
    run_cmd mkdir -p "$AGENTS_DIR"
    for spell in "${SPELLS[@]}"; do
      install_spell "$spell"
    done
    bridge_claude
    ;;
  list|loadout)
    list_loadout
    ;;
  repair)
    repair_loadout
    ;;
  unequip|remove|rm)
    [[ "${#SPELLS[@]}" -gt 0 ]] || die "unequip requires at least one spell"
    for spell in "${SPELLS[@]}"; do
      unequip_spell "$spell"
    done
    ;;
esac
