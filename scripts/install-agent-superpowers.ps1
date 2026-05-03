param(
    [switch]$SkipNetwork
)

$ErrorActionPreference = "Stop"

function Log {
    param([string]$Message)
    Write-Host "[install] $Message"
}

function Invoke-Step {
    param(
        [string]$Name,
        [scriptblock]$Body,
        [switch]$Optional
    )
    Log $Name
    try {
        & $Body
    } catch {
        if ($Optional) {
            Write-Warning "$Name failed: $($_.Exception.Message)"
        } else {
            throw
        }
    }
}

function Backup-Path {
    param(
        [string]$Path,
        [string]$Label
    )
    if (-not (Test-Path -LiteralPath $Path)) {
        Log "Backup skipped, missing: $Path"
        return
    }
    $safe = ($Label -replace '[^A-Za-z0-9._-]', '_')
    $dest = Join-Path $BackupRoot $safe
    Copy-Item -LiteralPath $Path -Destination $dest -Recurse -Force
    Log "Backed up $Path -> $dest"
}

function Ensure-GitRepo {
    param(
        [string]$Repo,
        [string]$Dest
    )
    if ($SkipNetwork) {
        Log "SkipNetwork set; not updating $Repo"
        return
    }
    if (Test-Path -LiteralPath (Join-Path $Dest ".git")) {
        git -C $Dest pull --ff-only
    } elseif (Test-Path -LiteralPath $Dest) {
        throw "Destination exists but is not a git repository: $Dest"
    } else {
        git clone $Repo $Dest
    }
}

function Ensure-Junction {
    param(
        [string]$LinkPath,
        [string]$TargetPath
    )
    New-Item -ItemType Directory -Force -Path (Split-Path -Parent $LinkPath) | Out-Null
    if (Test-Path -LiteralPath $LinkPath) {
        $item = Get-Item -LiteralPath $LinkPath -Force
        if ($item.LinkType -eq "Junction" -or $item.LinkType -eq "SymbolicLink") {
            $current = $item.Target
            if ($current -eq $TargetPath -or ($current -is [array] -and $current -contains $TargetPath)) {
                Log "Junction already points to $TargetPath"
                return
            }
            Remove-Item -LiteralPath $LinkPath -Force
        } else {
            $children = Get-ChildItem -LiteralPath $LinkPath -Force -ErrorAction SilentlyContinue
            if ($children.Count -eq 0) {
                Remove-Item -LiteralPath $LinkPath -Force
            } else {
                throw "Refusing to replace non-empty directory: $LinkPath"
            }
        }
    }
    cmd /c mklink /J "$LinkPath" "$TargetPath" | Out-Host
}

function Copy-RulePack {
    param(
        [string]$SourceRoot,
        [string]$DestRoot,
        [string[]]$Packs
    )
    New-Item -ItemType Directory -Force -Path $DestRoot | Out-Null
    foreach ($pack in $Packs) {
        $src = Join-Path $SourceRoot $pack
        $dest = Join-Path $DestRoot $pack
        if (-not (Test-Path -LiteralPath $src)) {
            Write-Warning "ECC rule pack missing, skipped: $src"
            continue
        }
        Copy-Item -LiteralPath $src -Destination $dest -Recurse -Force
        Log "Copied ECC rule pack: $pack"
    }
}

function Ensure-EccCursorRulesCompat {
    param(
        [string]$SourceRulesRoot,
        [string]$RepoRoot
    )
    $cursorRules = Join-Path $RepoRoot ".cursor\rules"
    New-Item -ItemType Directory -Force -Path $cursorRules | Out-Null
    foreach ($packDir in Get-ChildItem -LiteralPath $SourceRulesRoot -Directory) {
        foreach ($rule in Get-ChildItem -LiteralPath $packDir.FullName -File -Filter "*.md") {
            $base = [IO.Path]::GetFileNameWithoutExtension($rule.Name)
            $dest = Join-Path $cursorRules "$($packDir.Name)-$base.md"
            Copy-Item -LiteralPath $rule.FullName -Destination $dest -Force
        }
    }
    Log "Prepared ECC .cursor/rules compatibility files from $SourceRulesRoot"
}

function Resolve-Bash {
    $candidates = @()
    $git = Get-Command git -ErrorAction SilentlyContinue
    if ($git) {
        try {
            $execPath = (git --exec-path).Trim()
            if ($execPath) {
                $candidates += (Join-Path (Split-Path -Parent $execPath) "bin\bash.exe")
                $candidates += (Join-Path $execPath "bash.exe")
            }
        } catch {
            Write-Warning "Could not derive Git Bash from git --exec-path: $($_.Exception.Message)"
        }
    }
    $candidates += @(
        "D:\Program Files\Git\bin\bash.exe",
        "D:\Program Files\Git\usr\bin\bash.exe",
        "C:\Program Files\Git\bin\bash.exe",
        "C:\Program Files\Git\usr\bin\bash.exe"
    )
    foreach ($candidate in ($candidates | Select-Object -Unique)) {
        if (Test-Path -LiteralPath $candidate) {
            return $candidate
        }
    }
    $cmd = Get-Command bash -ErrorAction SilentlyContinue
    if ($cmd) {
        return $cmd.Source
    }
    throw "Could not find bash"
}

function Resolve-EccRulesRoot {
    param([string]$RepoRoot)
    $candidates = @(
        (Join-Path $RepoRoot ".cursor\rules"),
        (Join-Path $RepoRoot "docs\zh-CN\rules"),
        (Join-Path $RepoRoot "docs\en\rules"),
        (Join-Path $RepoRoot "docs\rules")
    )
    foreach ($candidate in $candidates) {
        if (Test-Path -LiteralPath (Join-Path $candidate "common")) {
            return $candidate
        }
    }
    throw "Could not find ECC rules root under $RepoRoot"
}

function Merge-JsonSettings {
    param([string]$SettingsPath)
    $dir = Split-Path -Parent $SettingsPath
    New-Item -ItemType Directory -Force -Path $dir | Out-Null
    if (Test-Path -LiteralPath $SettingsPath) {
        $raw = Get-Content -LiteralPath $SettingsPath -Raw
    } else {
        $raw = "{}"
    }

    $keys = @(
        "github.copilot.chat.codeGeneration.useInstructionFiles",
        "chat.useCustomizationsInParentRepositories"
    )

    $text = $raw
    foreach ($key in $keys) {
        $escaped = [regex]::Escape($key)
        $text = [regex]::Replace($text, "(?m)^\s*`"$escaped`"\s*:\s*(true|false)\s*,?\s*(\r?\n)?", "")
    }

    $text = $text.Trim()
    if ([string]::IsNullOrWhiteSpace($text) -or $text -eq "{}") {
        $text = "{`n}"
    }

    $text = [regex]::Replace($text, ",\s*}\s*$", "`n}")
    $insert = "  `"github.copilot.chat.codeGeneration.useInstructionFiles`": true,`n  `"chat.useCustomizationsInParentRepositories`": true"
    if ($text -match "^\s*{\s*}\s*$") {
        $text = "{`n$insert`n}"
    } else {
        $withoutClose = [regex]::Replace($text, "}\s*$", "")
        if ($withoutClose.TrimEnd() -match ",\s*$") {
            $text = $withoutClose.TrimEnd() + "`n$insert`n}"
        } else {
            $text = $withoutClose.TrimEnd() + ",`n$insert`n}"
        }
    }

    Set-Content -LiteralPath $SettingsPath -Value ($text + [Environment]::NewLine) -Encoding UTF8
    Log "Updated VS Code settings: $SettingsPath"
}

function Ensure-CodexAgents {
    param([string]$CodexAgentsPath)
    $markerBegin = "<!-- local-agent-superpowers:begin -->"
    $markerEnd = "<!-- local-agent-superpowers:end -->"
    $block = @"
$markerBegin
## Local Agent Superpowers

- Superpowers skills are installed through native skill discovery at ``~/.agents/skills/superpowers``.
- Everything Claude Code is synced into Codex global prompts/agents and should be used for search-first, security-aware, review-first workflows.
- Keep the existing Codex model provider and sandbox settings unless the user asks to change them.
$markerEnd
"@
    if (Test-Path -LiteralPath $CodexAgentsPath) {
        $content = Get-Content -LiteralPath $CodexAgentsPath -Raw
        $pattern = [regex]::Escape($markerBegin) + "(?s).*?" + [regex]::Escape($markerEnd)
        if ($content -match $pattern) {
            $content = [regex]::Replace($content, $pattern, $block)
        } else {
            $content = $content.TrimEnd() + [Environment]::NewLine + [Environment]::NewLine + $block + [Environment]::NewLine
        }
    } else {
        $content = "# Global Codex Instructions" + [Environment]::NewLine + [Environment]::NewLine + $block + [Environment]::NewLine
    }
    Set-Content -LiteralPath $CodexAgentsPath -Value $content -Encoding UTF8
    Log "Updated Codex global AGENTS.md: $CodexAgentsPath"
}

$Workspace = Split-Path -Parent $PSScriptRoot
$HomeDir = [Environment]::GetFolderPath("UserProfile")
$AppData = [Environment]::GetFolderPath("ApplicationData")
$Stamp = Get-Date -Format "yyyyMMdd-HHmmss"
$BackupRoot = Join-Path $Workspace "backups\agent-superpowers-$Stamp"
$VendorRoot = Join-Path $Workspace "vendor"
$CodexHome = Join-Path $HomeDir ".codex"
$ClaudeHome = Join-Path $HomeDir ".claude"
$AgentsHome = Join-Path $HomeDir ".agents"
$SuperpowersRepo = Join-Path $CodexHome "superpowers"
$EccRepo = Join-Path $VendorRoot "everything-claude-code"

New-Item -ItemType Directory -Force -Path $BackupRoot, $VendorRoot, $CodexHome, $ClaudeHome | Out-Null
Log "Backup root: $BackupRoot"

Backup-Path (Join-Path $CodexHome "config.toml") "codex-config.toml"
Backup-Path (Join-Path $CodexHome "AGENTS.md") "codex-AGENTS.md"
Backup-Path (Join-Path $ClaudeHome "settings.json") "claude-settings.json"
Backup-Path (Join-Path $HomeDir ".claude.json") "claude-root.json"
Backup-Path (Join-Path $ClaudeHome "plugins\known_marketplaces.json") "claude-known-marketplaces.json"
Backup-Path (Join-Path $AppData "Code\User\settings.json") "vscode-settings.json"

Invoke-Step "Install/update Superpowers for Codex native skill discovery" {
    Ensure-GitRepo "https://github.com/obra/superpowers.git" $SuperpowersRepo
    Ensure-Junction (Join-Path $AgentsHome "skills\superpowers") (Join-Path $SuperpowersRepo "skills")
}

Invoke-Step "Install/update Everything Claude Code local cache" {
    Ensure-GitRepo "https://github.com/affaan-m/everything-claude-code.git" $EccRepo
}

Invoke-Step "Install Claude Code Superpowers plugin" {
    claude plugin install superpowers@claude-plugins-official --scope user
} -Optional

Invoke-Step "Add Everything Claude Code Claude marketplace" {
    claude plugin marketplace add "https://github.com/affaan-m/everything-claude-code"
} -Optional

Invoke-Step "Install Everything Claude Code Claude plugin" {
    claude plugin install everything-claude-code@everything-claude-code --scope user
} -Optional

Invoke-Step "Copy selected ECC rule packs for Claude Code" {
    $cursorRules = Resolve-EccRulesRoot $EccRepo
    Ensure-EccCursorRulesCompat $cursorRules $EccRepo
    Copy-RulePack $cursorRules (Join-Path $ClaudeHome "rules\ecc") @("common", "typescript", "python")
}

Invoke-Step "Dry-run ECC to Codex sync" {
    $bash = Resolve-Bash
    & $bash (Join-Path $EccRepo "scripts\sync-ecc-to-codex.sh") --dry-run
}

Invoke-Step "Apply ECC to Codex sync" {
    $bash = Resolve-Bash
    & $bash (Join-Path $EccRepo "scripts\sync-ecc-to-codex.sh")
}

Invoke-Step "Merge local Codex global instruction marker" {
    Ensure-CodexAgents (Join-Path $CodexHome "AGENTS.md")
}

Invoke-Step "Skip VS Code Copilot extension installation" {
    Log "VS Code Chat/Copilot is treated as an existing client. This script only enables instruction-file consumption."
}

Invoke-Step "Merge VS Code agent settings" {
    Merge-JsonSettings (Join-Path $AppData "Code\User\settings.json")
}

Invoke-Step "Verification commands" {
    Invoke-Step "codex --version" { codex --version } -Optional
    Invoke-Step "claude --version" { claude --version } -Optional
    Invoke-Step "VS Code extensions" { code --list-extensions --show-versions } -Optional
    Invoke-Step "Claude marketplaces" { claude plugin marketplace list } -Optional
    Invoke-Step "Claude plugins" { claude plugin list } -Optional
    if (Test-Path -LiteralPath (Join-Path $AgentsHome "skills\superpowers")) {
        Get-Item -LiteralPath (Join-Path $AgentsHome "skills\superpowers") | Select-Object FullName, LinkType, Target
    }
    Get-Content -LiteralPath (Join-Path $CodexHome "config.toml") -TotalCount 80
}

Log "Done. Backups are in $BackupRoot"
