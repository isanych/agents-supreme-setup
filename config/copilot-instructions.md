# OpenCode Supreme Setup

This environment uses the OpenCode Supreme workflow.

## Core defaults

- Respond in English.
- Keep answers concise, direct, and implementation-first.
- Prefer repository-local instructions (`AGENTS.md`, `CLAUDE.md`, `.github/copilot-instructions.md`, `.github/instructions/**/*.instructions.md`) over this global file.

## Workflow

- Use installed skills, agents, and MCP integrations when they clearly match the task.
- Prefer repository build, test, and validation commands over generic commands.
- If a repository includes `.codegraph/`, prefer code graph tooling when available before broad text searches.
- Prefer the `gh` CLI for GitHub operations.

## Setup-specific notes

- This setup may also provision OpenCode config and Claude Code instructions on the same machine.
- Repository-specific instructions are more important than this global file.
