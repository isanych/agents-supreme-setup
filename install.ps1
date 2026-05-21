#!/usr/bin/env pwsh
# OpenCode Supreme Setup
# MIT License · Copyright (c) 2025 OpenCode Supreme Setup Contributors

param(
    [switch]$NonInteractive
)

$ErrorActionPreference = "Continue"
$startTime = Get-Date

$script:totalSteps = 10
$script:currentStep = 0
$script:completed = 0
$script:failed = 0

function Show-Banner {
    Clear-Host
    Write-Host "=================================================================" -ForegroundColor DarkCyan
    Write-Host "            O P E N C O D E   S U P R E M E   S E T U P          " -ForegroundColor Cyan -NoNewline
    Write-Host "=================================================================" -ForegroundColor DarkCyan
    Write-Host "  Repo: https://github.com/skeletorflet/opencode-supreme-setup" -ForegroundColor DarkGray
    Write-Host "=================================================================" -ForegroundColor DarkCyan
    Write-Host ""
}

function Invoke-Task {
    param(
        [Parameter(Mandatory=$true)][string]$Name,
        [Parameter(Mandatory=$true)][scriptblock]$Script,
        [scriptblock]$CheckBlock,
        [string]$SkipReason = "already installed"
    )
    $script:currentStep++
    $stepStr = "[{0,2}/{1}]" -f $script:currentStep, $script:totalSteps
    $namePadded = " $Name ".PadRight(45, '.')
    Write-Host -NoNewline "$stepStr$namePadded "

    if ($CheckBlock) {
        $alreadyDone = & $CheckBlock
        if ($alreadyDone) {
            Write-Host "[SKIP]" -ForegroundColor DarkGray
            Write-Host "         -> $SkipReason" -ForegroundColor DarkGray
            $script:completed++
            return
        }
    }

    try {
        & $Script
        $script:completed++
        Write-Host "[ OK ]" -ForegroundColor Green
    } catch {
        $script:failed++
        Write-Host "[FAIL]" -ForegroundColor Red
        Write-Host "         -> $($_.Exception.Message)" -ForegroundColor Red
        if ($Name -match "Prerequisites") { throw "Fatal Error: $_" }
    }
}

Show-Banner
if (-not $NonInteractive) {
    Write-Host "  Press ENTER to start or Ctrl+C to cancel... " -NoNewline -ForegroundColor Yellow
    $null = $Host.UI.RawUI.ReadKey("NoEcho,IncludeKeyDown")
    Write-Host "`n"
}

$script:repoRoot = $PSScriptRoot
if (-not $script:repoRoot -and $MyInvocation.MyCommand.Path) {
    $script:repoRoot = $MyInvocation.MyCommand.Path | Split-Path -Parent
}

# ── 1. Prerequisites ────────────────────────────────────────────────────────
Invoke-Task -Name "Prerequisites (Node.js & PowerShell)" -Script {
    $v = node --version 2>$null
    if (-not ($v -match 'v(1[89]|[2-9]\d)')) { throw "Node.js 18+ required. Got: $v" }
    if ($PSVersionTable.PSVersion.Major -lt 7) { throw "PowerShell 7+ required" }
}

# ── 2. Mass NPM Installation ────────────────────────────────────────────────
Invoke-Task -Name "Mass NPM Ecosystem (Core & Plugins)" -Script {
    $packages = @(
        "opencode-ai@latest", "bun", "openskills", 
        "opencode-snippets", "opencode-snip", "opencode-notify", "opencode-mem",
        "opencode-quota", "opencode-background-agents", "opencode-worktree",
        "opencode-dynamic-context-pruning", "opencode-smart-title", "ocwatch",
        "superpowers@git+https://github.com/obra/superpowers.git", "supermemory",
        "@code-yeongyu/comment-checker", "@ast-grep/cli", "@colbymchenry/codegraph"
    )
    $pkgString = $packages -join " "
    Invoke-Expression "npm install -g $pkgString *>&1 | Out-Null"
}

# ── 3. Spec-kit CLI ─────────────────────────────────────────────────────────
Invoke-Task -Name "Spec-kit CLI (spec-driven dev)" -Script {
    if (Get-Command uv -ErrorAction SilentlyContinue) {
        uv tool install specify-cli --from git+https://github.com/github/spec-kit.git *>&1 | Out-Null
    } else {
        npm install -g specify-cli *>&1 | Out-Null
    }
} -CheckBlock { [bool](Get-Command specify -ErrorAction SilentlyContinue) }

# ── 4. oh-my-openagent ──────────────────────────────────────────────────────
Invoke-Task -Name "oh-my-openagent (Bun runtime)" -Script {
    bunx oh-my-openagent install --no-tui --skip-auth *>&1 | Out-Null
}

# ── 5. GitHub CLI ───────────────────────────────────────────────────────────
Invoke-Task -Name "GitHub CLI (winget)" -Script {
     winget install --id GitHub.cli --silent --accept-package-agreements *>&1 | Out-Null
} -CheckBlock { [bool](Get-Command gh -ErrorAction SilentlyContinue) }

# ── 6. OpenSkills Collection ────────────────────────────────────────────────
Invoke-Task -Name "OpenSkills Repositories" -Script {
    $repos = @("anthropics/skills", "mattpocock/skills", "JuliusBrussee/caveman", "safishamsi/graphify", "nexu-io/open-design", "benjitaylor/agentation")
    foreach ($repo in $repos) { npx openskills install $repo -y *>&1 | Out-Null }
}

# ── 7. YAML Fix ─────────────────────────────────────────────────────────────
Invoke-Task -Name "YAML Patch (open-design-landing)" -Script {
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
    }
}

function Test-ToolAvailable {
    param([string[]]$Names)
    foreach ($name in $Names) {
        if (Get-Command $name -ErrorAction SilentlyContinue) { return $true }
    }
    return $false
}

function Sync-RepoFile {
    param(
        [Parameter(Mandatory=$true)][string]$RepoDir,
        [Parameter(Mandatory=$true)][string]$RelativePath,
        [Parameter(Mandatory=$true)][string]$Destination
    )

    $remoteBase = "https://raw.githubusercontent.com/skeletorflet/opencode-supreme-setup/master"
    $destinationDir = Split-Path -Path $Destination -Parent
    if ($destinationDir -and -not (Test-Path $destinationDir)) {
        New-Item -ItemType Directory -Path $destinationDir -Force | Out-Null
    }

    $localRelativePath = $RelativePath -replace '/', '\'
    $localPath = if ($RepoDir) { Join-Path $RepoDir $localRelativePath } else { $null }

    if ($localPath -and (Test-Path $localPath)) {
        Copy-Item -LiteralPath $localPath -Destination $Destination -Force
    } else {
        Invoke-RestMethod "$remoteBase/$RelativePath" -OutFile $Destination -ErrorAction Stop
    }
}

function Update-ManagedBlock {
    param(
        [Parameter(Mandatory=$true)][string]$Path,
        [Parameter(Mandatory=$true)][string]$BeginMarker,
        [Parameter(Mandatory=$true)][string]$EndMarker,
        [Parameter(Mandatory=$true)][string]$ContentPath
    )

    $content = [System.IO.File]::ReadAllText($ContentPath).Trim()
    $block = "$BeginMarker`n$content`n$EndMarker`n"
    $existing = if (Test-Path -LiteralPath $Path) { Get-Content -LiteralPath $Path -Raw } else { '' }
    $pattern = [regex]::Escape($BeginMarker) + '.*?' + [regex]::Escape($EndMarker) + '\r?\n?'
    $regex = [regex]::new($pattern, [System.Text.RegularExpressions.RegexOptions]::Singleline)
    $cleaned = $regex.Replace($existing, '').Trim()

    $destinationDir = Split-Path -Path $Path -Parent
    if ($destinationDir -and -not (Test-Path $destinationDir)) {
        New-Item -ItemType Directory -Path $destinationDir -Force | Out-Null
    }

    $newContent = if ([string]::IsNullOrWhiteSpace($cleaned)) {
        $block
    } else {
        "$block`n$cleaned`n"
    }

    [System.IO.File]::WriteAllText($Path, $newContent, [System.Text.UTF8Encoding]::new($false))
}

# ── 8. Config Sync ──────────────────────────────────────────────────────────
Invoke-Task -Name "Configurations Sync" -Script {
    $confDir = "$env:USERPROFILE\.config\opencode"
    $claudeDir = "$env:USERPROFILE\.claude"
    $copilotDir = "$env:USERPROFILE\.copilot"
    $repoDir = $script:repoRoot
    Sync-RepoFile -RepoDir $repoDir -RelativePath "config/opencode.json" -Destination (Join-Path $confDir "opencode.json")
    Sync-RepoFile -RepoDir $repoDir -RelativePath "config/oh-my-openagent.json" -Destination (Join-Path $confDir "oh-my-openagent.json")
    Sync-RepoFile -RepoDir $repoDir -RelativePath "config/AGENTS.md" -Destination (Join-Path $confDir "AGENTS.md")
    Sync-RepoFile -RepoDir $repoDir -RelativePath "config/skills/codegraph/SKILL.md" -Destination (Join-Path $confDir "skills\codegraph\SKILL.md")

    if ((Test-ToolAvailable @("claude")) -or (Test-Path $claudeDir)) {
        $claudeTemplate = Join-Path ([System.IO.Path]::GetTempPath()) ("opencode-supreme-claude-" + [guid]::NewGuid().ToString() + ".md")
        try {
            Sync-RepoFile -RepoDir $repoDir -RelativePath "config/CLAUDE.md" -Destination $claudeTemplate
            Update-ManagedBlock -Path (Join-Path $claudeDir "CLAUDE.md") -BeginMarker "<!-- opencode-supreme-setup:claude:begin -->" -EndMarker "<!-- opencode-supreme-setup:claude:end -->" -ContentPath $claudeTemplate
        } finally {
            if (Test-Path $claudeTemplate) { Remove-Item $claudeTemplate -Force -ErrorAction SilentlyContinue }
        }
    }

    if ((Test-ToolAvailable @("github-copilot", "copilot")) -or (Test-Path $copilotDir)) {
        $copilotTemplate = Join-Path ([System.IO.Path]::GetTempPath()) ("opencode-supreme-copilot-" + [guid]::NewGuid().ToString() + ".md")
        try {
            Sync-RepoFile -RepoDir $repoDir -RelativePath "config/copilot-instructions.md" -Destination $copilotTemplate
            Update-ManagedBlock -Path (Join-Path $copilotDir "copilot-instructions.md") -BeginMarker "<!-- opencode-supreme-setup:copilot:begin -->" -EndMarker "<!-- opencode-supreme-setup:copilot:end -->" -ContentPath $copilotTemplate
        } finally {
            if (Test-Path $copilotTemplate) { Remove-Item $copilotTemplate -Force -ErrorAction SilentlyContinue }
        }
    }
}

# ── 9. Post-Install: Agent Injection + Skills Paths ────────────────────────
Invoke-Task -Name "Post-Install: Config Hardening" -Script {
    $confDir = "$env:USERPROFILE\.config\opencode"
    $ocConfig = Get-Content "$confDir\opencode.json" -Raw | ConvertFrom-Json

    # 9a. Inject speckit agent if missing
    if (-not ($ocConfig.agent.PSObject.Properties.Name -contains 'speckit')) {
        $speckitConfig = @{
            mode = 'primary'
            description = 'SpecKit Agent — Spec-Driven Development end-to-end'
            model = 'opencode-go/deepseek-v4-flash'
            prompt = 'You are the SpecKit Agent. Execute the full 7-step SDD workflow: constitution, specify, clarify, plan, validate, tasks, implement. Always use /speckit.* commands. Never skip steps.'
        }
        $ocConfig.agent | Add-Member -NotePropertyName 'speckit' -NotePropertyValue $speckitConfig -Force
    }

    # 9b. Ensure all 3 skill paths are registered
    $requiredPaths = @("~/.config/opencode/skills", "~/.claude/skills", "~/.agents/skills")
    $currentPaths = @($ocConfig.skills.paths)
    $merged = $currentPaths + ($requiredPaths | Where-Object { $_ -notin $currentPaths })
    $ocConfig.skills.paths = $merged

    $ocConfig | ConvertTo-Json -Depth 10 | Set-Content "$confDir\opencode.json" -Force
} -CheckBlock {
    $confDir = "$env:USERPROFILE\.config\opencode"
    if (Test-Path "$confDir\opencode.json") {
        $ocConfig = Get-Content "$confDir\opencode.json" -Raw | ConvertFrom-Json
        $hasSpeckit = $ocConfig.agent.PSObject.Properties.Name -contains 'speckit'
        $hasAgentPath = $ocConfig.skills.paths -contains '~/.agents/skills'
        return ($hasSpeckit -and $hasAgentPath)
    }
    return $false
} -SkipReason "already fully configured"

# ── 10. Initialization & Health ─────────────────────────────────────────────
Invoke-Task -Name "CodeGraph Init & Health Check" -Script {
    if (Get-Command codegraph -ErrorAction SilentlyContinue) { codegraph init -i *>&1 | Out-Null }
    bunx oh-my-openagent doctor *>&1 | Out-Null
}

$duration = (Get-Date) - $startTime
Write-Host "`n=================================================================" -ForegroundColor DarkCyan

if ($script:failed -eq 0) {
    Write-Host "  [+] INSTALLATION COMPLETE" -ForegroundColor Green -NoNewline
    Write-Host " ($($duration.Minutes)m $($duration.Seconds)s)" -ForegroundColor DarkGray
    Write-Host "      Tasks: $script:completed OK, $script:failed failed" -ForegroundColor DarkGray
    Write-Host "`n  Quick start:" -ForegroundColor Cyan
    Write-Host "    > opencode                  " -ForegroundColor White -NoNewline; Write-Host "(Launch in caveman mode)" -ForegroundColor DarkGray
    Write-Host "    > opencode auth login       " -ForegroundColor White -NoNewline; Write-Host "(Authenticate account)" -ForegroundColor DarkGray
    Write-Host "    > ocwatch                   " -ForegroundColor White -NoNewline; Write-Host "(Open visual dashboard)" -ForegroundColor DarkGray
} else {
    Write-Host "  [!] INSTALLATION FINISHED WITH ERRORS" -ForegroundColor Yellow -NoNewline
    Write-Host " ($($duration.Minutes)m $($duration.Seconds)s)" -ForegroundColor DarkGray
    Write-Host "      Tasks: $script:completed OK, $script:failed failed" -ForegroundColor Red
    Write-Host "      Please review the failing steps above." -ForegroundColor DarkGray
}
Write-Host "=================================================================`n" -ForegroundColor DarkCyan
