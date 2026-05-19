#!/usr/bin/env pwsh
# OpenCode Supreme Setup — Full Installer
# MIT License · Copyright (c) 2025 OpenCode Supreme Setup Contributors
#
# Installs everything: prerequisites → runtime → orchestrator → plugins → skills → devtools → config → health checks
# Estimated time: 3-5 minutes depending on network speed.

param(
    [switch]$NonInteractive
)

$ErrorActionPreference = "Continue"
$startTime = Get-Date
$script:completed = 0
$script:failed = 0
$script:total = 0

function Write-Step {
    param([string]$Label, [string]$Status, [string]$Detail)
    $icon = switch ($Status) {
        "running" { "  " }
        "ok"      { "OK" }
        "fail"    { "FAIL" }
        "skip"    { "SKIP" }
        "info"    { " .." }
        default   { "    " }
    }
    if ($Status -eq "running") {
        Write-Host -NoNewline "[$script:completed/$script:total]  $icon  $Label... "
    } elseif ($Status -eq "ok") {
        Write-Host "[OK]" -ForegroundColor Green
    } elseif ($Status -eq "fail") {
        Write-Host "[FAIL]" -ForegroundColor Red
        if ($Detail) { Write-Host "       $Detail" -ForegroundColor DarkGray }
    } elseif ($Status -eq "skip") {
        Write-Host "[SKIP] $Detail" -ForegroundColor DarkGray
    } elseif ($Status -eq "info") {
        Write-Host "  $icon  $Label" -ForegroundColor DarkGray
    }
}

function Invoke-Step {
    param([string]$Name, [scriptblock]$Script, [string]$SkipMsg)
    $script:total++
    Write-Step -Label $Name -Status running

    if ($SkipMsg) {
        $check = & $Script -CheckOnly
        if ($check) { Write-Step -Label $Name -Status skip -Detail $SkipMsg; return }
    }

    try {
        & $Script
        $script:completed++
        Write-Step -Label $Name -Status ok
    } catch {
        $script:failed++
        Write-Step -Label $Name -Status fail -Detail $_.Exception.Message
        if ($Name -match "Critical") { throw "Fatal: $_" }
    }
}

function Install-WithCheck {
    param([string]$Name, [scriptblock]$Check, [scriptblock]$Install)
    $already = & $Check
    Invoke-Step -Name $Name -Script { if (-not $already) { & $Install } } -SkipMsg $(if ($already) { "already installed" })
}

# ═══════════════════════════════════════════════════════════════════════════════
Write-Step -Label "OpenCode Supreme Setup — Full Installation" -Status info
Write-Step -Label "Estimated time: 3-5 minutes" -Status info
Write-Step -Status info
if (-not $NonInteractive) {
    Write-Host "  Press ENTER to start or Ctrl+C to cancel... " -NoNewline
    $null = $Host.UI.RawUI.ReadKey("NoEcho,IncludeKeyDown")
}
# ═══════════════════════════════════════════════════════════════════════════════

# ── 1. Prerequisites ────────────────────────────────────────────────────────
Write-Step -Status info

Invoke-Step -Name "Node.js 18+" -Script {
    $v = node --version 2>$null
    if (-not ($v -match 'v(1[89]|[2-9]\d)')) { throw "Node.js 18+ required. Got: $v" }
} -SkipMsg "found"

Invoke-Step -Name "PowerShell 7+" -Script {
    if ($PSVersionTable.PSVersion.Major -lt 7) { throw "PowerShell 7+ required" }
} -SkipMsg "found"

# ── 2. Runtime Environment ───────────────────────────────────────────────────
Write-Step -Status info

Install-WithCheck -Name "OpenCode CLI" `
    -Check { Get-Command opencode -ErrorAction SilentlyContinue } `
    -Install { npm install -g opencode-ai@latest *>&1 | Out-Null }

Install-WithCheck -Name "Bun runtime" `
    -Check { Get-Command bun -ErrorAction SilentlyContinue } `
    -Install { npm install -g bun *>&1 | Out-Null }

Install-WithCheck -Name "openskills CLI" `
    -Check { Get-Command openskills -ErrorAction SilentlyContinue } `
    -Install { npm install -g openskills *>&1 | Out-Null }

# ── 3. oh-my-openagent ──────────────────────────────────────────────────────
Write-Step -Status info

Invoke-Step -Name "oh-my-openagent" -Script {
    bunx oh-my-openagent install --no-tui --skip-auth *>&1 | Out-Null
}

# ── 4. Plugins (13) ──────────────────────────────────────────────────────────
Write-Step -Status info

$plugins = @(
    "opencode-snippets", "opencode-snip", "opencode-notify", "opencode-mem",
    "opencode-quota", "opencode-background-agents", "opencode-worktree",
    "opencode-dynamic-context-pruning", "opencode-smart-title", "ocwatch"
)
foreach ($pkg in $plugins) {
    Invoke-Step -Name $pkg -Script { npm install -g $using:pkg *>&1 | Out-Null }
}

Invoke-Step -Name "superpowers" -Script {
    npm install -g superpowers@git+https://github.com/obra/superpowers.git *>&1 | Out-Null
}

Invoke-Step -Name "supermemory" -Script {
    npm install -g supermemory *>&1 | Out-Null
}

# ── 5. OpenSkills Collection ─────────────────────────────────────────────────
Write-Step -Status info

Invoke-Step -Name "anthropics/skills" -Script {
    npx openskills install anthropics/skills -y *>&1 | Out-Null
}
Invoke-Step -Name "mattpocock/skills" -Script {
    npx openskills install mattpocock/skills -y *>&1 | Out-Null
}
Invoke-Step -Name "JuliusBrussee/caveman" -Script {
    npx openskills install JuliusBrussee/caveman -y *>&1 | Out-Null
}
Invoke-Step -Name "safishamsi/graphify" -Script {
    npx openskills install safishamsi/graphify -y *>&1 | Out-Null
}
Invoke-Step -Name "nexu-io/open-design" -Script {
    npx openskills install nexu-io/open-design -y *>&1 | Out-Null
}

# ── 6. Developer Tools ───────────────────────────────────────────────────────
Write-Step -Status info

Install-WithCheck -Name "comment-checker" `
    -Check { Get-Command comment-checker -ErrorAction SilentlyContinue } `
    -Install { npm install -g @code-yeongyu/comment-checker *>&1 | Out-Null }

Install-WithCheck -Name "ast-grep" `
    -Check { Get-Command ast-grep -ErrorAction SilentlyContinue } `
    -Install { npm install -g @ast-grep/cli *>&1 | Out-Null }

Install-WithCheck -Name "GitHub CLI" `
    -Check { Get-Command gh -ErrorAction SilentlyContinue } `
    -Install { winget install --id GitHub.cli --silent --accept-package-agreements *>&1 | Out-Null }

Invoke-Step -Name "spec-kit CLI" -Script {
    if (-not (Get-Command specify -ErrorAction SilentlyContinue)) {
        if (Get-Command uv -ErrorAction SilentlyContinue) {
            uv tool install specify-cli --from git+https://github.com/github/spec-kit.git *>&1 | Out-Null
        } else {
            npm install -g specify-cli *>&1 | Out-Null
        }
    }
} -SkipMsg "already installed"

Install-WithCheck -Name "codegraph" `
    -Check { Get-Command codegraph -ErrorAction SilentlyContinue } `
    -Install { npm install -g @colbymchenry/codegraph *>&1 | Out-Null }

# ── 7. YAML Fix ──────────────────────────────────────────────────────────────
Write-Step -Status info

$skillFixPath = Join-Path $PWD ".claude\skills\open-design-landing\SKILL.md"
if (Test-Path $skillFixPath) {
    $bt = [char]0x60
    $old = "    description: Provider for $bt" + "image_strategy: generate$bt" + ". fal.ai is faster."
    $new = "    description: 'Provider for $bt" + "image_strategy: generate$bt" + ". fal.ai is faster.'"
    $content = [System.IO.File]::ReadAllText($skillFixPath)
    if ($content.Contains($old)) {
        $content = $content.Replace($old, $new)
        [System.IO.File]::WriteAllText($skillFixPath, $content)
    }
    Invoke-Step -Name "YAML fix (open-design-landing)" -Script { $true } -SkipMsg "checked"
}

# ── 8. Config Sync ───────────────────────────────────────────────────────────
Write-Step -Status info

$confDir = "$env:USERPROFILE\.config\opencode"
$repoDir = Split-Path -Parent $MyInvocation.MyCommand.Path 2>$null

if (-not (Test-Path $confDir)) { New-Item -ItemType Directory -Path $confDir -Force | Out-Null }

$configFiles = @(
    @("config\opencode.json", "opencode.json"),
    @("config\oh-my-openagent.json", "oh-my-openagent.json"),
    @("config\AGENTS.md", "AGENTS.md")
)

if ($repoDir -and (Test-Path "$repoDir\config")) {
    foreach ($cf in $configFiles) {
        $src = Join-Path $repoDir $cf[0]
        $dst = Join-Path $confDir $cf[1]
        Copy-Item -LiteralPath $src -Destination $dst -Force
        Invoke-Step -Name "Config: $($cf[1])" -Script { $true } -SkipMsg "synced"
    }
    # codegraph skill
    $skillSrc = Join-Path $repoDir "config\skills\codegraph\SKILL.md"
    $skillDst = Join-Path $confDir "skills\codegraph\SKILL.md"
    if (Test-Path $skillSrc) {
        $null = New-Item -ItemType Directory -Path (Split-Path $skillDst -Parent) -Force
        Copy-Item -LiteralPath $skillSrc -Destination $skillDst -Force
        Invoke-Step -Name "Config: codegraph skill" -Script { $true } -SkipMsg "synced"
    }
} else {
    $remoteBase = "https://raw.githubusercontent.com/skeletorflet/opencode-supreme-setup/master"
    foreach ($cf in $configFiles) {
        $url = "$remoteBase/$($cf[0])"
        $dst = Join-Path $confDir $cf[1]
        Invoke-RestMethod $url -OutFile $dst -ErrorAction Stop
        Invoke-Step -Name "Config: $($cf[1])" -Script { $true } -SkipMsg "downloaded"
    }
}

# ── 9. SpecKit Agent Injection ───────────────────────────────────────────────
Write-Step -Status info

$ocConfig = Get-Content "$confDir\opencode.json" -Raw | ConvertFrom-Json
$hasSpeckit = $ocConfig.agent.PSObject.Properties.Name -contains 'speckit'
if (-not $hasSpeckit) {
    $speckitConfig = @{
        mode = 'primary'
        description = 'SpecKit Agent — Spec-Driven Development end-to-end'
        model = 'opencode-go/deepseek-v4-flash'
        prompt = 'You are the SpecKit Agent. Execute the full 7-step SDD workflow: constitution, specify, clarify, plan, validate, tasks, implement. Always use /speckit.* commands. Never skip steps.'
    }
    $ocConfig.agent | Add-Member -NotePropertyName 'speckit' -NotePropertyValue $speckitConfig -Force
    $ocConfig | ConvertTo-Json -Depth 10 | Set-Content "$confDir\opencode.json" -Force
    Invoke-Step -Name "SpecKit agent injected" -Script { $true } -SkipMsg "verified"
} else {
    Invoke-Step -Name "SpecKit agent verified" -Script { $true } -SkipMsg "present"
}

# ── 10. CodeGraph Init ───────────────────────────────────────────────────────
Write-Step -Status info

Invoke-Step -Name "codegraph init" -Script {
    if (Get-Command codegraph -ErrorAction SilentlyContinue) { codegraph init -i *>&1 | Out-Null }
} -SkipMsg "skipped (not available)"

# ── 11. Health Check ─────────────────────────────────────────────────────────
Write-Step -Status info

Invoke-Step -Name "oh-my-openagent doctor" -Script {
    bunx oh-my-openagent doctor *>&1 | Out-Null
}

# ═══════════════════════════════════════════════════════════════════════════════
Write-Step -Status info
$duration = (Get-Date) - $startTime

if ($script:failed -eq 0) {
    Write-Host "  Installation complete! ($($duration.Minutes)m $($duration.Seconds)s)" -ForegroundColor Green
    Write-Host "  Tasks: $script:completed OK, $script:failed failed" -ForegroundColor DarkGray
    Write-Host ""
    Write-Host "  Quick start:" -ForegroundColor Cyan
    Write-Host "    opencode                  Launch OpenCode (caveman mode default)" -ForegroundColor DarkGray
    Write-Host "    opencode auth login       Authenticate your account" -ForegroundColor DarkGray
    Write-Host "    ocwatch                   Open visual dashboard" -ForegroundColor DarkGray
} else {
    Write-Host "  Installation finished with $script:failed failures" -ForegroundColor Yellow
    Write-Host "  Tasks: $script:completed OK, $script:failed failed" -ForegroundColor DarkGray
    Write-Host "  Some components may need manual installation."
}
Write-Host "  Repo: https://github.com/skeletorflet/opencode-supreme-setup" -ForegroundColor DarkGray
