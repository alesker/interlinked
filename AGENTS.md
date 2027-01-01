# Repository Notes

## Scope
- This repo is the active source of truth for the agentic AI capabilities setup.
- The `baseline` Stow module targets `~`: `baseline/.agents/` maps to `~/.agents/`, and `baseline/.config/opencode/` maps to `~/.config/opencode/`. Edit this repo rather than the live configuration directories.

## Key Files
- `baseline/.config/opencode/opencode.json` is the main OpenCode config.
- `baseline/.agents/AGENTS.md` is the shared global instruction file; OpenCode loads it through its `instructions` setting.
- `agents/*.md` define shared agents with `name`, `description`, and a Markdown prompt. Match each name to its filename and OpenCode agent ID.
- `opencode.json` owns agent models, modes, visibility, ordered permissions, and built-in overrides. Preserve permission order when editing.
- `interlink.sh` links installed `~/.agents/` content into Claude Code. Use `--check` to inspect links without changing them.
- `skills/*/SKILL.md` define shared skills. OpenCode discovers them through `~/.agents/skills`. Keep names aligned with references in `baseline/.agents/AGENTS.md` and agent instructions.
- `templates/` contains shared authoring templates.
- `baseline/.agents/` links to `agents/`, `skills/`, and `templates/`. `baseline/.config/opencode/agents` uses the same shared agent definitions.

## Guardrails
- When editing instructions, preserve their intent, scope, requirement strength, and exceptions unless a behavior change is explicitly requested.
- After edits, check JSON/Markdown syntax and referenced names/files.
- Do not re-link unless explicitly asked.
- Do not rename agents, skills, commands, or plugins unless updating `README.md` and instruction references.
