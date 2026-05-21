# GitHub Copilot Instructions

Use this repository as an OpenCode configuration and installer project, not a typical application codebase.

## Source of truth

- `AGENTS.md` is the canonical OpenCode prompt and ecosystem reference.
- `CLAUDE.md` and this file are compatibility layers for Claude Code and GitHub Copilot CLI; keep the repo-maintenance rules aligned across all three files.

## Key maintenance rules

- When the documented ecosystem changes, update the related claims together in `README.md`, `AGENTS.md`, `config/AGENTS.md`, `config/opencode.json`, and `config/oh-my-openagent.json`.
- Keep Bash and PowerShell implementations in sync: `install.sh` with `install.ps1`, and `scripts/test.sh` with `scripts/test.ps1`.
- If you add or remove entries under `config/skills/`, update `config/skills.txt`, the docs that mention the skill count, and the validation logic if needed.
- `.claude/skills/` are bundled assets for the setup; do not treat them as generated noise.

## Key files

- `README.md`: public project overview and install docs.
- `CONTRIBUTING.md`: contributor workflow and maintenance conventions.
- `config/`: reference OpenCode config payload copied by the installers.
- `install.sh`, `install.ps1`, `uninstall.sh`, `uninstall.ps1`: install/uninstall flows.
- `scripts/test.sh`, `scripts/test.ps1`, `scripts/skill-audit.sh`: validation and consistency checks.

## Validation

- Run `bash scripts/test.sh --strict` after changes.
- Run `pwsh ./scripts/test.ps1 -Strict` when PowerShell is available.
