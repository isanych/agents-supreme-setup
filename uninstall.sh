#!/usr/bin/env bash
# OpenCode Supreme Setup — Uninstaller
# curl -fsSL https://raw.githubusercontent.com/skeletorflet/opencode-supreme-setup/master/uninstall.sh | bash

set -o pipefail

NeonPink='\033[38;5;198m'
NeonCyan='\033[38;5;51m'
NeonGreen='\033[38;5;46m'
NeonRed='\033[38;5;196m'
DarkGray='\033[38;5;238m'
MedGray='\033[38;5;244m'
White='\033[38;5;231m'
Yellow='\033[38;5;226m'
Reset='\033[0m'
Bold='\033[1m'

CONF="$HOME/.config/opencode"

step_ok()   { printf "  ${NeonGreen}✔${Reset} ${White}%-40s${Reset}${DarkGray}%s${Reset}\n" "$1" "$2"; }
step_fail() { printf "  ${NeonRed}✖${Reset} ${White}%-40s${Reset}${NeonRed}%s${Reset}\n" "$1" "$2"; }
step_skip() { printf "  ${DarkGray}·${Reset} ${White}%-40s${Reset}${DarkGray}%s${Reset}\n" "$1" "$2"; }

remove_npm() {
  local pkg="$1"
  if npm uninstall -g "$pkg" >/dev/null 2>&1; then step_ok "$pkg" "removed"
  else step_skip "$pkg" "not found / skipped"; fi
}

ask() {
  local q="$1" default="${2:-n}" yn
  [[ "$default" == y ]] && yn="${NeonGreen}Y${Reset}${DarkGray}/n${Reset}" || yn="${DarkGray}y/${Reset}${NeonGreen}N${Reset}"
  printf "  ${NeonPink}?${Reset} %-28s ${DarkGray}[${Reset}%b${DarkGray}]${Reset} > " "$q" "$yn"
  local ans; IFS= read -r ans
  [[ -z "$ans" ]] && ans="$default"
  [[ "$ans" =~ ^[Yy] ]]
}

remove_managed_block() {
  local target="$1" begin_marker="$2" end_marker="$3"
  python3 - "$target" "$begin_marker" "$end_marker" <<'PY'
import pathlib
import re
import sys

target = pathlib.Path(sys.argv[1]).expanduser()
begin_marker = sys.argv[2]
end_marker = sys.argv[3]

if not target.exists():
    sys.exit(1)

text = target.read_text(encoding="utf-8")
pattern = re.compile(re.escape(begin_marker) + r".*?" + re.escape(end_marker) + r"\n?", re.S)
updated, count = pattern.subn("", text)
if count == 0:
    sys.exit(2)

cleaned = updated.strip()
if cleaned:
    target.write_text(cleaned + "\n", encoding="utf-8")
else:
    target.unlink()
PY
}

NPM_PACKAGES=(
  "opencode-ai" "bun" "opencode-snippets" "opencode-snip" "opencode-notify"
  "opencode-mem" "opencode-quota" "opencode-background-agents" "opencode-worktree"
  "opencode-dynamic-context-pruning" "opencode-smart-title" "ocwatch"
  "openskills" "@code-yeongyu/comment-checker" "@ast-grep/cli"
)

clear
printf "\n"
W=$(tput cols 2>/dev/null || echo 70)
BORDER=$(printf '═%.0s' $(seq 1 $(( W - 4 ))))
printf "  ${NeonPink}╔%s╗${Reset}\n" "$BORDER"
printf "  ${NeonPink}║${Reset} ${Bold}${NeonPink}◈ OPENCODE SUPREME SETUP${Reset}  ${DarkGray}│${Reset}  ${NeonRed}${Bold}UNINSTALLER${Reset}%*s${NeonPink}║${Reset}\n" "$(( W - 4 - 48 ))" ""
printf "  ${NeonPink}╚%s╝${Reset}\n" "$BORDER"
printf "\n"
printf "  ${NeonRed}This will remove ALL packages and config installed by the setup.${Reset}\n"
printf "  ${DarkGray}Config dir: %s${Reset}\n\n" "$CONF"

if ! ask "Are you sure" n; then
  printf "\n  ${DarkGray}Aborted. Nothing was changed.${Reset}\n\n"
  exit 0
fi
printf "\n"

# ── Step 1: npm packages ──────────────────────────────────────────────────────
printf "  ${NeonCyan}── npm packages %s${Reset}\n" "$(printf '─%.0s' {1..41})"
for pkg in "${NPM_PACKAGES[@]}"; do remove_npm "$pkg"; done

# ── Step 2: bun ───────────────────────────────────────────────────────────────
printf "\n  ${NeonCyan}── bun runtime %s${Reset}\n" "$(printf '─%.0s' {1..42})"
BUN_DIR="$HOME/.bun"
if [[ -d "$BUN_DIR" ]]; then
  if rm -rf "$BUN_DIR" 2>/dev/null; then step_ok "~/.bun directory" "removed"
  else step_fail "~/.bun directory" "permission error"; fi
else step_skip "~/.bun directory" "not found"; fi

for profile in "$HOME/.bashrc" "$HOME/.zshrc" "$HOME/.bash_profile" "$HOME/.profile"; do
  if [[ -f "$profile" ]] && grep -q '\.bun' "$profile" 2>/dev/null; then
    sed -i '/\.bun/d' "$profile" 2>/dev/null && step_ok "Removed bun from $profile" ""
  fi
done

# ── Step 3: oh-my-openagent ───────────────────────────────────────────────────
printf "\n  ${NeonCyan}── oh-my-openagent %s${Reset}\n" "$(printf '─%.0s' {1..38})"
if command -v bunx &>/dev/null; then
  if bunx oh-my-openagent uninstall --force >/dev/null 2>&1; then step_ok "oh-my-openagent" "uninstalled via bunx"
  else remove_npm "oh-my-openagent"; fi
else remove_npm "oh-my-openagent"; fi

# ── Step 4: Config directory ──────────────────────────────────────────────────
printf "\n  ${NeonCyan}── config & skills %s${Reset}\n" "$(printf '─%.0s' {1..38})"
if ask "Remove ~/.config/opencode" y; then
  if [[ -d "$CONF" ]]; then
    if rm -rf "$CONF" 2>/dev/null; then step_ok "$CONF" "removed"
    else step_fail "$CONF" "permission error — try: sudo rm -rf $CONF"; fi
  else step_skip "$CONF" "not found"; fi
else step_skip "Config dir kept" "skipped by user"; fi

# ── Step 5: XDG / local state ─────────────────────────────────────────────────
for extra in "$HOME/.local/share/opencode" "$HOME/.local/state/opencode" "$HOME/.cache/opencode"; do
  if [[ -d "$extra" ]]; then rm -rf "$extra" 2>/dev/null && step_ok "$extra" "removed"; fi
done

# ── Step 6: Claude / Copilot managed instructions ─────────────────────────────
printf "\n  ${NeonCyan}── ai compatibility %s${Reset}\n" "$(printf '─%.0s' {1..36})"
if ask "Remove Claude/Copilot blocks" y; then
  if remove_managed_block "$HOME/.claude/CLAUDE.md" "<!-- opencode-supreme-setup:claude:begin -->" "<!-- opencode-supreme-setup:claude:end -->" 2>/dev/null; then
    step_ok "~/.claude/CLAUDE.md" "managed block removed"
  else
    step_skip "~/.claude/CLAUDE.md" "not managed / not found"
  fi

  if remove_managed_block "$HOME/.copilot/copilot-instructions.md" "<!-- opencode-supreme-setup:copilot:begin -->" "<!-- opencode-supreme-setup:copilot:end -->" 2>/dev/null; then
    step_ok "~/.copilot/copilot-instructions.md" "managed block removed"
  else
    step_skip "~/.copilot/copilot-instructions.md" "not managed / not found"
  fi
else
  step_skip "Claude/Copilot blocks kept" "skipped by user"
fi

# ── Step 7: logs ──────────────────────────────────────────────────────────────
printf "\n  ${NeonCyan}── cleanup logs %s${Reset}\n" "$(printf '─%.0s' {1..41})"
LOG_COUNT=$(find /tmp -maxdepth 1 -name 'oc_setup_*.log' 2>/dev/null | wc -l)
if [[ "$LOG_COUNT" -gt 0 ]]; then
  find /tmp -maxdepth 1 -name 'oc_setup_*.log' -delete 2>/dev/null
  step_ok "$LOG_COUNT install log(s)" "removed from /tmp"
else step_skip "install logs" "none found"; fi

printf "\n  ${NeonGreen}${Bold}UNINSTALL COMPLETE${Reset}\n"
printf "  ${DarkGray}%s${Reset}\n" "$(printf '─%.0s' {1..50})"
printf "  ${DarkGray}opencode and all supreme setup components have been removed.${Reset}\n"
printf "  ${DarkGray}Restart your terminal to clear any stale PATH entries.${Reset}\n\n"
