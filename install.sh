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

tool_available() {
    local tool
    for tool in "$@"; do
        if command -v "$tool" &>/dev/null; then
            return 0
        fi
    done
    return 1
}

is_root() {
    [ "${EUID:-$(id -u)}" -eq 0 ]
}

apt_install_cmd() {
    if is_root; then
        apt "$@"
    elif command -v sudo &>/dev/null; then
        sudo apt "$@"
    else
        echo "sudo is required to install packages with apt" >&2
        return 1
    fi
}

show_ubuntu_tool_install_help() {
    local missing_tools=("$@")
    local step=1

    echo -e "${RED}Missing required tools:${NC} ${missing_tools[*]}"
    echo -e "${YELLOW}This installer expects npm, npx, and bunx to already be available.${NC}"
    echo -e "${CYAN}Ubuntu install recommendations:${NC}"

    if ! tool_available npm || ! tool_available npx; then
        echo "  ${step}. Install Node.js (includes npm and npx):"
        if is_root; then
            echo "     apt update"
            echo "     apt install -y curl ca-certificates"
            echo "     curl -fsSL https://deb.nodesource.com/setup_lts.x | bash -"
            echo "     apt install -y nodejs"
        else
            echo "     sudo apt update"
            echo "     sudo apt install -y curl ca-certificates"
            echo "     curl -fsSL https://deb.nodesource.com/setup_lts.x | sudo -E bash -"
            echo "     sudo apt install -y nodejs"
        fi
        step=$((step + 1))
    fi

    if ! tool_available bunx; then
        echo "  ${step}. Install Bun (provides bunx):"
        echo "     curl -fsSL https://bun.sh/install | bash"
        echo "     source ~/.bashrc"
        step=$((step + 1))
    fi

    echo "  ${step}. Confirm the tools are available:"
    for tool in "${missing_tools[@]}"; do
        echo "     $tool --version"
    done
    step=$((step + 1))
    echo "  ${step}. Re-run ./install.sh"
}

require_expected_tools() {
    local missing_tools=()
    local tool

    for tool in npm npx bunx; do
        if ! tool_available "$tool"; then
            missing_tools+=("$tool")
        fi
    done

    if [ "${#missing_tools[@]}" -gt 0 ]; then
        echo ""
        show_ubuntu_tool_install_help "${missing_tools[@]}"
        exit 1
    fi
}

sync_repo_file() {
    local relative_path="$1" destination="$2" remote_base="$3"
    mkdir -p "$(dirname "$destination")"
    if [ -f "$REPO_DIR/$relative_path" ]; then
        cp "$REPO_DIR/$relative_path" "$destination" 2>/dev/null
    else
        curl -fsSL "$remote_base/$relative_path" -o "$destination"
    fi
}

upsert_managed_block() {
    local target="$1" begin_marker="$2" end_marker="$3" content_path="$4"
    mkdir -p "$(dirname "$target")"
    python3 - "$target" "$begin_marker" "$end_marker" "$content_path" <<'PY'
import pathlib
import re
import sys

target = pathlib.Path(sys.argv[1]).expanduser()
begin_marker = sys.argv[2]
end_marker = sys.argv[3]
content_path = pathlib.Path(sys.argv[4]).expanduser()
content = content_path.read_text(encoding="utf-8").strip()
block = f"{begin_marker}\n{content}\n{end_marker}\n"

existing = target.read_text(encoding="utf-8") if target.exists() else ""
pattern = re.compile(re.escape(begin_marker) + r".*?" + re.escape(end_marker) + r"\n?", re.S)
cleaned = pattern.sub("", existing).strip()

target.parent.mkdir(parents=True, exist_ok=True)
if cleaned:
    target.write_text(block + "\n" + cleaned + "\n", encoding="utf-8")
else:
    target.write_text(block, encoding="utf-8")
PY
}

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" 2>/dev/null && pwd)"
require_expected_tools

show_banner
echo ""
echo -e "  ${YELLOW}Press ENTER to start or Ctrl+C to cancel...${NC}"
read -r </dev/tty 2>/dev/null || true
echo ""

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
    'if command -v brew &>/dev/null; then brew install gh 2>&1 | tail -1; elif command -v apt &>/dev/null; then apt_install_cmd install -y gh 2>&1 | tail -1; else command -v gh; fi' \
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
    'remote="https://raw.githubusercontent.com/skeletorflet/opencode-supreme-setup/master"; conf_dir="$HOME/.config/opencode"; sync_repo_file "config/opencode.json" "$conf_dir/opencode.json" "$remote"; sync_repo_file "config/oh-my-openagent.json" "$conf_dir/oh-my-openagent.json" "$remote"; sync_repo_file "config/AGENTS.md" "$conf_dir/AGENTS.md" "$remote"; sync_repo_file "config/skills/codegraph/SKILL.md" "$conf_dir/skills/codegraph/SKILL.md" "$remote"; if tool_available claude || [ -d "$HOME/.claude" ]; then claude_tmp=$(mktemp); sync_repo_file "config/CLAUDE.md" "$claude_tmp" "$remote"; upsert_managed_block "$HOME/.claude/CLAUDE.md" "<!-- opencode-supreme-setup:claude:begin -->" "<!-- opencode-supreme-setup:claude:end -->" "$claude_tmp"; rm -f "$claude_tmp"; fi; if tool_available github-copilot copilot || [ -d "$HOME/.copilot" ]; then copilot_tmp=$(mktemp); sync_repo_file "config/copilot-instructions.md" "$copilot_tmp" "$remote"; upsert_managed_block "$HOME/.copilot/copilot-instructions.md" "<!-- opencode-supreme-setup:copilot:begin -->" "<!-- opencode-supreme-setup:copilot:end -->" "$copilot_tmp"; rm -f "$copilot_tmp"; fi'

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
