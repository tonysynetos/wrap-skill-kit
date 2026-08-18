
$ErrorActionPreference = 'SilentlyContinue'
try { [Console]::OutputEncoding = [System.Text.Encoding]::UTF8 } catch {}

$cwd = Get-Location

function Find-GitRoot($start) {
    $dir = Get-Item $start
    while ($dir -ne $null) {
        if (Test-Path (Join-Path $dir.FullName ".git")) { return $dir.FullName }
        $dir = $dir.Parent
    }
    return $null
}

# Optional: if you have one "main planning" repo whose live-state file lives at a fixed
# path regardless of cwd naming conventions, set it here. Leave $null to skip this special
# case entirely and rely on the generic HANDOFF.md/STATUS.md/NEXT_STEPS.md search below.
$specialFolder = $null
$specialFolderStateFile = "output\next-actions.md"

function Find-ContextFiles($root) {
    if (-not $root -or -not (Test-Path $root)) { return @() }

    foreach ($relative in @("docs\HANDOFF.md", "_docs\HANDOFF.md", "HANDOFF.md")) {
        $candidate = Join-Path $root $relative
        if (Test-Path $candidate) { return @($candidate) }
    }

    $statusFiles = @()
    foreach ($relative in @("STATUS.md", "NEXT_STEPS.md")) {
        $candidate = Join-Path $root $relative
        if (Test-Path $candidate) { $statusFiles += $candidate }
    }
    return $statusFiles
}

$gitRoot = Find-GitRoot $cwd.Path
$targetFiles = @()

if ($specialFolder -and $cwd.Path -eq $specialFolder) {
    $targetFiles = @((Join-Path $specialFolder $specialFolderStateFile))
} else {
    $searchRoots = @($cwd.Path)
    if ($gitRoot -and $gitRoot -ne $cwd.Path) { $searchRoots += $gitRoot }

    foreach ($root in $searchRoots) {
        $targetFiles = @(Find-ContextFiles $root)
        if ($targetFiles.Count -gt 0) { break }
    }

    # Sub-repositories under a shared umbrella folder can inherit the umbrella's handoff
    # file when they don't yet have their own live-state file.
    if ($targetFiles.Count -eq 0) {
        $ancestor = if ($gitRoot) { (Get-Item $gitRoot).Parent } else { (Get-Item $cwd.Path).Parent }
        while ($ancestor -ne $null) {
            $candidate = Join-Path $ancestor.FullName "_docs\HANDOFF.md"
            if (Test-Path $candidate) {
                $targetFiles = @($candidate)
                break
            }
            $ancestor = $ancestor.Parent
        }
    }
}

$targetFiles = @($targetFiles | Where-Object { $_ -and (Test-Path $_) } | Select-Object -Unique)
if ($targetFiles.Count -eq 0) { exit 0 }

# Read as UTF-8 so em-dashes / smart quotes do not mojibake in injected context.
# This script remains ASCII so Windows PowerShell 5.1 parses it reliably.
$sections = @()
foreach ($targetFile in $targetFiles) {
    $content = Get-Content -Path $targetFile -Raw -Encoding UTF8
    if ([string]::IsNullOrWhiteSpace($content)) { continue }

    $mtime = (Get-Item $targetFile).LastWriteTime
    $ageDays = [math]::Floor(((Get-Date) - $mtime).TotalDays)
    $ageNote = if ($ageDays -le 0) { "today" } elseif ($ageDays -eq 1) { "1 day ago" } else { "$ageDays days ago" }

    # Prefer the small RESUME block. A file expected to carry markers that has lost them
    # gets a warning instead of a raw-content dump. Legacy per-repo files
    # (HANDOFF.md/STATUS.md/NEXT_STEPS.md found via the generic search) never had markers
    # by design, so they keep the capped-raw fallback unchanged.
    $isSpecialFolderFile = $specialFolder -and ($targetFile -eq (Join-Path $specialFolder $specialFolderStateFile))
    if ($content -match '(?s)<!--\s*RESUME:START\s*-->(.*?)<!--\s*RESUME:END\s*-->') {
        $payload = $matches[1].Trim()
    } elseif ($isSpecialFolderFile) {
        $payload = "[RESUME:START/END markers missing from $specialFolderStateFile - the Resume Map is stale/broken. Read the file directly before assuming its state.]"
    } else {
        $cap = if ($targetFiles.Count -gt 1) { 3500 } else { 6000 }
        if ($content.Length -gt $cap) {
            $payload = $content.Substring(0, $cap) + "`n`n[truncated - open the source file for the rest]"
        } else {
            $payload = $content
        }
    }

    $sections += "Source: $targetFile (updated $ageNote)`n$payload"
}

if ($sections.Count -eq 0) { exit 0 }

$gitSnapshot = $null
if ($gitRoot) {
    $gitLines = @(& git -C $gitRoot status --short --branch 2>$null | Select-Object -First 80)
    if ($gitLines.Count -gt 0) { $gitSnapshot = $gitLines -join "`n" }
}

$context = "Last-session resume map. This is a MAP, not proof or orders: verify it against the live files and git, then follow your actual prompt.`n`n" + ($sections -join "`n`n---`n`n")
if ($gitSnapshot) {
    $context += "`n`nLive git snapshot (authoritative for branch/dirty state):`n$gitSnapshot"
}

$output = @{
    hookSpecificOutput = @{
        hookEventName = "SessionStart"
        additionalContext = $context
    }
}

$output | ConvertTo-Json -Depth 5 -Compress
exit 0
