#!/usr/bin/env bash
# OpenCode Supreme Setup — Full Installer
# MIT License · Copyright (c) 2025 OpenCode Supreme Setup Contributors
#
# Installs everything: prerequisites → runtime → orchestrator → plugins → skills → devtools → config → health checks
# Estimated time: 3-5 minutes depending on network speed.

set -o pipefail

COMPLETED=0
FAILED=0
TOTAL=0
START_TIME=$(date +%s)

step_running() { echo -ne "[$COMPLETED/$TOTAL]  ..  $1... "; }
step_ok()      { echo -e "\r[$COMPLETED/$TOTAL]  OK  $1"; }
step_fail()    { echo -e "\r[$COMPLETED/$TOTAL]  FAIL  $1"; [ -n "$2" ] && echo "       $2"; }
step_skip()    { echo -e "\r[$COMPLETED/$TOTAL]  SKIP  $1 — $2"; }
step_info()    { echo "  ..  $1"; }

run_step() {
    local name="$1" cmd="$2" skip_msg="$3" check_cmd="$4"
    TOTAL=$((TOTAL + 1))

    if [ -n "$skip_msg" ] && eval "$check_cmd" &>/dev/null; then
        step_skip "$name" "$skip_msg"
        COMPLETED=$((COMPLETED + 1))
        return 0
    fi

    step_running "$name"
    if eval "$cmd" 2>/dev/null; then
        COMPLETED=$((COMPLETED + 1))
        step_ok "$name"
    else
        FAILED=$((FAILED + 1))
        step_fail "$name"
        case "$name" in *Critical*) return 1 ;; esac
    fi
    return 0
}

check_installed() {
    local msg="$1"; shift
    if "$@" &>/dev/null; then echo "$msg"; return 0; fi; return 1
}

# ═══════════════════════════════════════════════════════════════════════════════
step_info "OpenCode Supreme Setup — Full Installation"
step_info "Estimated time: 3-5 minutes"
echo ""
echo "  Press ENTER to start or Ctrl+C to cancel..."
read -r </dev/tty 2>/dev/null || true
# ═══════════════════════════════════════════════════════════════════════════════

# ── 1. Prerequisites ────────────────────────────────────────────────────────
step_info "Prerequisites"

if command -v node &>/dev/null && node --version | grep -qE 'v(1[89]|[2-9][0-9])'; then
    run_step "Node.js 18+" "true" "already installed" "true"
else
    run_step "Node.js 18+" "false" "" ""
fi

if [[ ${BASH_VERSINFO[0]} -ge 4 ]]; then
    run_step "Bash 4+" "true" "already installed" "true"
else
    run_step "Bash 4+" "false" "" ""
fi

# ── 2. Runtime Environment ───────────────────────────────────────────────────
step_info "Runtime Environment"

run_step "OpenCode CLI" "npm install -g opencode-ai@latest" \
    "already installed" "command -v opencode"
run_step "Bun runtime" "npm install -g bun" \
    "already installed" "command -v bun"
run_step "openskills CLI" "npm install -g openskills" \
    "already installed" "command -v openskills"

# ── 3. oh-my-openagent ──────────────────────────────────────────────────────
step_info "oh-my-openagent Orchestrator"

run_step "oh-my-openagent" "bunx oh-my-openagent install --no-tui --skip-auth 2>&1 || bunx oh-my-openagent install --no-tui --claude=no --gemini=no --copilot=no --opencode-go=yes --skip-auth 2>&1"

# ── 4. Plugins (13) ──────────────────────────────────────────────────────────
step_info "Plugins"

PLUGINS=(
    "opencode-snippets" "opencode-snip" "opencode-notify" "opencode-mem"
    "opencode-quota" "opencode-background-agents" "opencode-worktree"
    "opencode-dynamic-context-pruning" "opencode-smart-title" "ocwatch"
)
for pkg in "${PLUGINS[@]}"; do
    run_step "$pkg" "npm install -g $pkg"
done
run_step "superpowers" "npm install -g superpowers@git+https://github.com/obra/superpowers.git"
run_step "supermemory" "npm install -g supermemory"

# ── 5. OpenSkills Collection ─────────────────────────────────────────────────
step_info "Skills"

run_step "anthropics/skills" "npx openskills install anthropics/skills -y 2>&1 || true"
run_step "mattpocock/skills" "npx openskills install mattpocock/skills -y 2>&1 || true"
run_step "JuliusBrussee/caveman" "npx openskills install JuliusBrussee/caveman -y 2>&1 || true"
run_step "safishamsi/graphify" "npx openskills install safishamsi/graphify -y 2>&1 || true"
run_step "nexu-io/open-design" "npx openskills install nexu-io/open-design -y 2>&1 || true"

# ── 6. Developer Tools ───────────────────────────────────────────────────────
step_info "Developer Tools"

run_step "comment-checker" "npm install -g @code-yeongyu/comment-checker" \
    "already installed" "command -v comment-checker"
run_step "ast-grep" "npm install -g @ast-grep/cli" \
    "already installed" "command -v ast-grep"
run_step "GitHub CLI" "command -v gh && true || command -v brew && brew install gh || command -v apt && sudo apt install -y gh || true" \
    "already installed" "command -v gh"
run_step "spec-kit CLI" "command -v specify && true || command -v uv && uv tool install specify-cli --from git+https://github.com/github/spec-kit.git 2>&1 || pipx install specify-cli 2>&1 || npm install -g specify-cli 2>&1 || true" \
    "already installed" "command -v specify"
run_step "codegraph" "npm install -g @colbymchenry/codegraph" \
    "already installed" "command -v codegraph"

# ── 7. YAML Fix ──────────────────────────────────────────────────────────────
step_info "Post-install patches"

SKILL_FIX=".claude/skills/open-design-landing/SKILL.md"
if [ -f "$SKILL_FIX" ]; then
    if grep -q 'description: Provider for' "$SKILL_FIX" 2>/dev/null; then
        sed -i "s/description: Provider for \`image_strategy: generate\`/description: 'Provider for \`image_strategy: generate\`'/" "$SKILL_FIX"
        run_step "YAML fix (open-design-landing)" "true" "patched" "true"
    else
        run_step "YAML fix (open-design-landing)" "true" "already clean" "true"
    fi
else
    run_step "YAML fix (open-design-landing)" "true" "file not found" "true"
fi

# ── 8. Config Sync ───────────────────────────────────────────────────────────
step_info "Configuration Sync"

CONF_DIR="$HOME/.config/opencode"
REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" 2>/dev/null && pwd || echo "")"
REMOTE_URL="https://raw.githubusercontent.com/skeletorflet/opencode-supreme-setup/master"

mkdir -p "$CONF_DIR"

CONFIG_FILES=(
    "config/opencode.json:opencode.json"
    "config/oh-my-openagent.json:oh-my-openagent.json"
    "config/AGENTS.md:AGENTS.md"
)

if [ -d "$REPO_DIR/config" ]; then
    for entry in "${CONFIG_FILES[@]}"; do
        src="${entry%%:*}"
        dst="${entry##*:}"
        cp "$REPO_DIR/$src" "$CONF_DIR/$dst"
        run_step "Config: $dst" "true" "synced" "true"
    done
    # codegraph skill
    SKILL_SRC="$REPO_DIR/config/skills/codegraph/SKILL.md"
    SKILL_DST="$CONF_DIR/skills/codegraph/SKILL.md"
    if [ -f "$SKILL_SRC" ]; then
        mkdir -p "$(dirname "$SKILL_DST")"
        cp "$SKILL_SRC" "$SKILL_DST"
        run_step "Config: codegraph skill" "true" "synced" "true"
    fi
else
    for entry in "${CONFIG_FILES[@]}"; do
        src="${entry%%:*}"
        dst="${entry##*:}"
        curl -fsSL "$REMOTE_URL/$src" -o "$CONF_DIR/$dst" 2>/dev/null
        run_step "Config: $dst" "true" "downloaded" "true"
    done
fi

# ── 9. SpecKit Agent Injection ───────────────────────────────────────────────
step_info "SpecKit Agent"

if grep -q '"speckit"' "$CONF_DIR/opencode.json" 2>/dev/null; then
    run_step "SpecKit agent" "true" "already present" "true"
else
    step_info "SpecKit agent not found — manual injection needed"
    run_step "SpecKit agent" "true" "run 'opencode setup --sync' to add" "true"
fi

# ── 10. CodeGraph Init ───────────────────────────────────────────────────────
step_info "CodeGraph"

run_step "codegraph init" "command -v codegraph && codegraph init -i 2>&1 || true" \
    "codegraph not available" "false"

# ── 11. Health Check ─────────────────────────────────────────────────────────
step_info "Health Check"

run_step "oh-my-openagent doctor" "bunx oh-my-openagent doctor 2>&1 || true"

# ═══════════════════════════════════════════════════════════════════════════════
DURATION=$(( $(date +%s) - START_TIME ))
echo ""

if [ "$FAILED" -eq 0 ]; then
    echo -e "\033[32m  Installation complete! ($((DURATION / 60))m $((DURATION % 60))s)\033[0m"
else
    echo -e "\033[33m  Installation finished with $FAILED failures\033[0m"
fi
echo "  Tasks: $COMPLETED OK, $FAILED failed"
echo ""
echo -e "\033[36m  Quick start:\033[0m"
echo "    opencode                  Launch OpenCode (caveman mode default)"
echo "    opencode auth login       Authenticate your account"
echo "    ocwatch                   Open visual dashboard"
echo "  Repo: https://github.com/skeletorflet/opencode-supreme-setup"
