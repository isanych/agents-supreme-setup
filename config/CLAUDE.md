# OpenCode Supreme Setup

This machine is configured for the OpenCode Supreme workflow.

## Core defaults

- Respond in English.
- Be concise, direct, and implementation-first.
- Prefer the most specific instructions available: project `CLAUDE.md`, project `AGENTS.md`, and path-scoped rules override this global file.

## Workflow

- Use available skills before reinventing workflows that are already installed.
- Prefer repository-local build, test, and validation commands over generic fallbacks.
- If a repository includes `.codegraph/`, prefer code graph tooling when available before broad text searches.
- For GitHub operations, prefer the `gh` CLI.

## Setup-specific notes

- This setup may also install OpenCode config, Claude skills, and Copilot custom instructions on the same machine.
- If a repository includes its own `CLAUDE.md`, follow the repository file for project-specific behavior.
