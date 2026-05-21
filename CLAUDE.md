# Claude Code Instructions

This repository is OpenCode-first, but Claude Code should follow the same maintenance rules when editing it.

## Source of truth

- Treat `AGENTS.md` as the canonical OpenCode ecosystem reference.
- Keep this file and `.github/copilot-instructions.md` aligned with the repo-maintenance guidance in `AGENTS.md`.

## Key maintenance rules

- When agent, plugin, MCP, or skill counts change, update the matching claims in `README.md`, `AGENTS.md`, `config/AGENTS.md`, and any affected config files.
- Keep the paired scripts behaviorally aligned: `install.sh` with `install.ps1`, and `scripts/test.sh` with `scripts/test.ps1`.
- If `config/skills/` changes, also update `config/skills.txt` and any docs that describe the skill inventory.
- Treat OpenCode-specific tool names in the docs as product documentation, not as required commands for Claude Code itself.

## Key files

- `config/opencode.json` and `config/oh-my-openagent.json`: reference configs synced by the installers.
- `config/AGENTS.md`: template instructions copied into the user OpenCode config.
- `.claude/skills/`: bundled project-level skill definitions.
- `install.sh` and `install.ps1`: installer entry points.
- `scripts/test.sh` and `scripts/test.ps1`: repository validation suites.

## Validation

- Run `bash scripts/test.sh --strict` after changes.
- Run `pwsh ./scripts/test.ps1 -Strict` too when PowerShell is available.
