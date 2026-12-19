# Repository Notes

## Scope
- This repo is the active source of truth for the agentic AI capabilities setup.
- Both Stow modules target `~`: `agents/.agents/` maps to `~/.agents/`, and `opencode/.config/opencode/` maps to `~/.config/opencode/`. Edit this repo rather than the live configuration directories.

## Key Files
- `opencode/.config/opencode/opencode.json` is the main OpenCode config.
- `agents/.agents/AGENTS.md` is the shared global instruction file; OpenCode loads it through its `instructions` setting.
- `agents/.agents/agents/*.md` define shared agents with `name`, `description`, and a Markdown prompt. Match each name to its filename and OpenCode agent ID.
- `opencode.json` owns agent models, modes, visibility, ordered permissions, and built-in overrides. Preserve permission order when editing.
- `interlink.sh` links installed `~/.agents/` content into the selected harnesses. Use `--check` to inspect links without changing them.
- `agents/.agents/skills/*/SKILL.md` define shared skills; OpenCode discovers them through `~/.agents/skills`. Keep names aligned with references in `agents/.agents/AGENTS.md` and agent instructions.
- `agents/.agents/templates/` contains shared authoring templates.
- `agents/.agents/` contains shared capabilities, including skills and instructions.

## Guardrails
- After edits, check JSON/Markdown syntax and referenced names/files.
- Do not re-link unless explicitly asked.
- Do not rename agents, skills, commands, or plugins unless updating `README.md` and instruction references.
