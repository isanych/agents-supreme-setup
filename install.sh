#!/usr/bin/env bash
# OpenCode Supreme Setup
# MIT License · Copyright (c) 2025 OpenCode Supreme Setup Contributors

set -o pipefail
CURRENT=0
COMPLETED=0
FAILED=0
START_TIME=$(date +%s)

GREEN='\033[32m'
RED='\033[31m'
YELLOW='\033[33m'
CYAN='\033[36m'
DARK='\033[90m'
NC='\033[0m'

show_banner() {
    echo -e "${CYAN}=================================================================${NC}"
    echo -e "${CYAN}   O P E N C O D E   S U P R E M E   S E T U P${NC}"
    echo -e "${CYAN}=================================================================${NC}"
    echo -e "${DARK}  Repo: https://github.com/skeletorflet/opencode-supreme-setup${NC}"
    echo -e "${CYAN}=================================================================${NC}"
}

invoke_task() {
    local name="$1" cmd="$2" check_cmd="$3" skip_msg="$4"
    CURRENT=$((CURRENT + 1))
    local padded
    padded=$(printf " %-45s" "$name")
    printf "[%2d/10]%s " "$CURRENT" "$padded"

    if [ -n "$check_cmd" ]; then
        if eval "$check_cmd" &>/dev/null; then
            echo -e "${DARK}[SKIP]${NC}"
            echo -e "         ${DARK}-> $skip_msg${NC}"
            COMPLETED=$((COMPLETED + 1))
            return 0
        fi
    fi

    if eval "$cmd" 2>/dev/null; then
        COMPLETED=$((COMPLETED + 1))
        echo -e "${GREEN}[ OK ]${NC}"
    else
        FAILED=$((FAILED + 1))
        echo -e "${RED}[FAIL]${NC}"
        case "$name" in *Prerequisites*) return 1 ;; esac
    fi
    return 0
}

show_banner
echo ""
echo -e "  ${YELLOW}Press ENTER to start or Ctrl+C to cancel...${NC}"
read -r </dev/tty 2>/dev/null || true
echo ""

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" 2>/dev/null && pwd)"

# ── 1. Prerequisites ────────────────────────────────────────────────────────
invoke_task "Prerequisites (Node.js & Bash)" \
    'node_ver=$(node --version 2>/dev/null); if ! echo "$node_ver" | grep -qE "v(1[89]|[2-9][0-9])"; then false; fi; if [ "${BASH_VERSINFO[0]:-0}" -lt 4 ]; then false; fi'

# ── 2. Mass NPM Installation ────────────────────────────────────────────────
invoke_task "Mass NPM Ecosystem (Core & Plugins)" \
    'npm install -g opencode-ai@latest bun openskills opencode-snippets opencode-snip opencode-notify opencode-mem opencode-quota opencode-background-agents opencode-worktree opencode-dynamic-context-pruning opencode-smart-title ocwatch "superpowers@git+https://github.com/obra/superpowers.git" supermemory @code-yeongyu/comment-checker @ast-grep/cli @colbymchenry/codegraph 2>&1 | tail -1'

# ── 3. Spec-kit CLI ─────────────────────────────────────────────────────────
invoke_task "Spec-kit CLI (spec-driven dev)" \
    'if command -v uv &>/dev/null; then uv tool install specify-cli --from git+https://github.com/github/spec-kit.git 2>&1 | tail -1; else npm install -g specify-cli 2>&1 | tail -1; fi' \
    'command -v specify' \
    "already installed"

# ── 4. oh-my-openagent ──────────────────────────────────────────────────────
invoke_task "oh-my-openagent (Bun runtime)" \
    'bunx oh-my-openagent install --no-tui --skip-auth 2>&1 | tail -1'

# ── 5. GitHub CLI ───────────────────────────────────────────────────────────
invoke_task "GitHub CLI" \
    'if command -v brew &>/dev/null; then brew install gh 2>&1 | tail -1; elif command -v apt &>/dev/null; then sudo apt install -y gh 2>&1 | tail -1; else command -v gh; fi' \
    'command -v gh' \
    "already installed"

# ── 6. OpenSkills Collection ────────────────────────────────────────────────
invoke_task "OpenSkills Repositories" \
    'for repo in anthropics/skills mattpocock/skills JuliusBrussee/caveman safishamsi/graphify nexu-io/open-design benjitaylor/agentation; do npx openskills install "$repo" -y 2>&1 | tail -1; done'

# ── 7. YAML Fix ─────────────────────────────────────────────────────────────
invoke_task "YAML Patch (open-design-landing)" \
    'skill_path="$REPO_DIR/.claude/skills/open-design-landing/SKILL.md"; if [ -f "$skill_path" ] && grep -q "description: Provider for" "$skill_path" 2>/dev/null; then sed -i "s/description: Provider for \`image_strategy: generate\`/description: '\''Provider for \`image_strategy: generate\`'\''/" "$skill_path"; fi'

# ── 8. Config Sync ──────────────────────────────────────────────────────────
invoke_task "Configurations Sync" \
    'conf_dir="$HOME/.config/opencode"; mkdir -p "$conf_dir"; if [ -d "$REPO_DIR/config" ]; then cp "$REPO_DIR/config/opencode.json" "$conf_dir/opencode.json" 2>/dev/null; cp "$REPO_DIR/config/oh-my-openagent.json" "$conf_dir/oh-my-openagent.json" 2>/dev/null; cp "$REPO_DIR/config/AGENTS.md" "$conf_dir/AGENTS.md" 2>/dev/null; sk_src="$REPO_DIR/config/skills/codegraph/SKILL.md"; if [ -f "$sk_src" ]; then mkdir -p "$conf_dir/skills/codegraph"; cp "$sk_src" "$conf_dir/skills/codegraph/SKILL.md"; fi; else remote="https://raw.githubusercontent.com/skeletorflet/opencode-supreme-setup/master"; curl -fsSL "$remote/config/opencode.json" -o "$conf_dir/opencode.json"; curl -fsSL "$remote/config/oh-my-openagent.json" -o "$conf_dir/oh-my-openagent.json"; curl -fsSL "$remote/config/AGENTS.md" -o "$conf_dir/AGENTS.md"; fi'

# ── 9. Post-Install: Config Hardening ──────────────────────────────────────
invoke_task "Post-Install: Config Hardening" \
    'conf_dir="$HOME/.config/opencode"; python3 -c "
import json, sys, os
conf_dir = os.environ.get(\"conf_dir\", os.path.expanduser(\"~/.config/opencode\"))
cfg_path = os.path.join(conf_dir, \"opencode.json\")
with open(cfg_path) as f: cfg = json.load(f)

# 9a. Inject speckit agent if missing
agents = cfg.get(\"agent\", {})
if \"speckit\" not in agents:
    agents[\"speckit\"] = {
        \"mode\": \"primary\",
        \"description\": \"SpecKit Agent — Spec-Driven Development end-to-end\",
        \"model\": \"opencode-go/deepseek-v4-flash\",
        \"prompt\": \"You are the SpecKit Agent. Execute the full 7-step SDD workflow: constitution, specify, clarify, plan, validate, tasks, implement. Always use /speckit.* commands. Never skip steps.\"
    }
    cfg[\"agent\"] = agents

# 9b. Ensure all 3 skill paths are registered
required_paths = [\"~/.config/opencode/skills\", \"~/.claude/skills\", \"~/.agents/skills\"]
current_paths = cfg.get(\"skills\", {}).get(\"paths\", [])
merged = current_paths + [p for p in required_paths if p not in current_paths]
cfg.setdefault(\"skills\", {})[\"paths\"] = merged

with open(cfg_path, \"w\") as f: json.dump(cfg, f, indent=2)
print(\"configured\")
" 2>/dev/null' \
    'python3 -c "import json; cfg=json.load(open(os.path.expanduser(\"~/.config/opencode/opencode.json\"))); a=cfg.get(\"agent\",{}); p=cfg.get(\"skills\",{}).get(\"paths\",[]); import sys; sys.exit(0 if \"speckit\" in a and \"~/.agents/skills\" in p else 1)" 2>/dev/null' \
    "already fully configured"

# ── 10. Initialization & Health ─────────────────────────────────────────────
invoke_task "CodeGraph Init & Health Check" \
    'command -v codegraph &>/dev/null && codegraph init -i 2>&1 | tail -1; bunx oh-my-openagent doctor 2>&1 | tail -1'

DURATION=$(( $(date +%s) - START_TIME ))
echo ""
echo -e "${CYAN}=================================================================${NC}"

if [ "$FAILED" -eq 0 ]; then
    echo -e "${GREEN}  [+] INSTALLATION COMPLETE${NC}${DARK} ($((DURATION / 60))m $((DURATION % 60))s)${NC}"
    echo -e "${DARK}      Tasks: $COMPLETED OK, $FAILED failed${NC}"
else
    echo -e "${YELLOW}  [!] INSTALLATION FINISHED WITH ERRORS${NC}${DARK} ($((DURATION / 60))m $((DURATION % 60))s)${NC}"
    echo -e "${RED}      Tasks: $COMPLETED OK, $FAILED failed${NC}"
    echo -e "${DARK}      Please review the failing steps above.${NC}"
fi
echo -e "${CYAN}=================================================================${NC}"
echo -e "${CYAN}  Quick start:${NC}"
echo -e "    ${DARK}>${NC} opencode                  ${DARK}(Launch in caveman mode)${NC}"
echo -e "    ${DARK}>${NC} opencode auth login       ${DARK}(Authenticate account)${NC}"
echo -e "    ${DARK}>${NC} ocwatch                   ${DARK}(Open visual dashboard)${NC}"
echo -e "${CYAN}=================================================================${NC}"
