# AGENTS

OpenCode Supreme Setup — full agent, plugin, and skill ecosystem reference.

## Primary Agents

| Agent | Description |
|-------|-------------|
| `caveman` | **Default** — Ultra-efficient coder, zero fluff, max output |
| `@spec-architect` | Spec-Driven Development — creates SPEC.md from requirements |
| `@speckit` | Full SpecKit SDD from zero to working build (7 steps) |
| `@self-healer` | Autonomous debugging — fixes build/test failures silently |
| `@security-auditor` | Security audit — finds vulns, secrets, injection risks |
| `@refactor` | Code refactoring specialist — reduces duplication, modernizes |
| `@docs-writer` | Documentation writer — clear, concise markdown docs |

## Sub-Agents (oh-my-openagent)

| Agent | Category | Purpose |
|-------|----------|---------|
| `sisyphus` | — | Main orchestrator, persistent loops, boulder tracking |
| `oracle` | ultrabrain | Deep analysis, architecture, and research |
| `librarian` | quick | External reference grep — docs, OSS examples |
| `explore` | quick | Internal codebase exploration and pattern discovery |
| `multimodal-looker` | visual-engineering | Image/visual analysis |
| `prometheus` | deep | Strategic planning, Prometheus plan agent |
| `metis` | deep | Technical design, problem-solving, pre-planning |
| `momus` | writing | Critique, review, plan evaluation |
| `atlas` | unspecified-high | Heavy implementation work |
| `sisyphus-junior` | unspecified-low | Lightweight task execution, category-routed |

## Agent Categories

| Category | Domain | Use Case |
|----------|--------|----------|
| `visual-engineering` | Frontend, UI/UX, design, styling, animation | All visual/UI work |
| `ultrabrain` | Hard logic, architecture, algorithms | Complex reasoning |
| `deep` | Goal-oriented autonomous research + implementation | End-to-end feature work |
| `artistry` | Creative, unconventional problem-solving | Beyond standard patterns |
| `quick` | Trivial tasks, single-file edits, typos | Simple fixes |
| `unspecified-low` | General low-effort work | Non-domain-specific small tasks |
| `unspecified-high` | General high-effort work | Non-domain-specific complex tasks |
| `writing` | Documentation, prose, technical writing | Docs and content |

## Plugins (13)

| Plugin | Role |
|--------|------|
| `oh-my-openagent` | Agent orchestration, Team Mode, sub-agents, MCPs, fallback |
| `opencode-snippets` | `#snippet` inline text expansion |
| `opencode-snip` | Auto `snip` prefix for 60-90% token reduction on shell output |
| `opencode-notify` | Native OS notifications on task completion |
| `opencode-mem` | Persistent vector-DB memory with web UI (localhost:4747) |
| `opencode-quota` | Token usage and cost tracking |
| `opencode-background-agents` | Async delegation (8 concurrent, 5 model-specific) |
| `opencode-worktree` | Zero-friction isolated git worktrees |
| `opencode-dynamic-context-pruning` | Auto-prune obsolete tool outputs after N turns |
| `opencode-smart-title` | Auto-generated meaningful session titles |
| `ocwatch` | Real-time agent activity dashboard |
| `superpowers` | Workflow engine — brainstorming, TDD, subagent-dev, debugging |
| `supermemory` | Cross-session persistent knowledge |

## Skills Ecosystem

- **343+ unique skills** from 3 sources:
  - `~/.claude/skills/` (326) — Anthropic marketplace CKMs, community plugins
  - `~/.agents/skills/` (9) — build-your-own-x, compress, find-skills, skill-sync
  - Project `.claude/skills/` (334) — full install + 8 project-unique skills
- **Categories**: Frontend, Backend, Languages, Mobile/Desktop, Databases, AI/ML, DevOps, Design, Creative, HTML Decks (50+), Media, Methodology, Workflow
- **MCP Servers**: web-search (Tavily), pdf-reader, google-drive, memory-plus, codegraph

## Team Mode

Enabled with `team_mode.enabled: true` in oh-my-openagent.json.
Supports 8 max parallel members, task system with `blockedBy` dependencies, team messaging, shutdown approval workflow.

## OpenCode Tool Mapping

Skills referencing Claude Code tools must use OpenCode equivalents:

| Skill Reference | OpenCode Tool |
|-----------------|---------------|
| `TodoWrite` | `task_create` |
| `TodoWrite` mark complete | `task_update(status="completed")` |
| `TodoWrite` mark in_progress | `task_update(status="in_progress")` |
| List `TodoWrite` | `task_list()` |
| Get `TodoWrite` | `task_get(id)` |

NEVER call `todoWrite` — it will fail. Use the `task_*` tools above.

## SpecKit Agent

### @speckit
Unified Spec-Driven Development agent — complete 7-step workflow.
Runs autonomously: constitution → specify → clarify → plan → validate → tasks → implement.
Uses real /speckit.* commands via the official spec-kit CLI.

### Workflow
1. User: @speckit [idea or requirement]
2. Agent executes all 7 steps automatically using /speckit.* commands
3. Agent delivers production-ready code + full .specify/ artifact set
4. Agent prompts you to test the running app

## CodeGraph

CodeGraph is initialized (`.codegraph/` exists). Use `codegraph_search` / `codegraph_callers` / `codegraph_callees` / `codegraph_impact` / `codegraph_node` as primary exploration tools. CodeGraph takes priority over grep/glob for code understanding.
