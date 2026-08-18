# Stop hook: nudge to /wrap when the session crosses ~150 turns.
# Reminder only -- never blocks, never auto-wraps. Re-fires every +50 turns past the first nudge
# so a long session doesn't get one warning and then go silent.
# Built 2026-08-10 (estate-optimization-audit H1) -- long sessions are the single biggest cost
# lever measured (47 sessions >400 turns = 75% of spend; marginal $/turn rises ~3x past 400).
# Silent on any failure -- never blocks the stop.

$ErrorActionPreference = 'SilentlyContinue'
try { [Console]::InputEncoding = [System.Text.Encoding]::UTF8 } catch {}

$raw = [Console]::In.ReadToEnd()
$o = $null
try { $o = $raw | ConvertFrom-Json } catch {}
if (-not $o -or -not $o.transcript_path -or -not (Test-Path $o.transcript_path)) { exit 0 }

$turns = 0
foreach ($ln in [System.IO.File]::ReadLines($o.transcript_path)) {
    if ($ln -match '"usage"') { $turns++ }
}
if ($turns -lt 150) { exit 0 }

$threshold = [Math]::Floor($turns / 50) * 50
if ($threshold -lt 150) { exit 0 }

$sid = if ($o.session_id) { $o.session_id } else { "unknown" }
$stateDir = Join-Path $env:USERPROFILE ".claude\wrap-nudge-state"
if (-not (Test-Path $stateDir)) { New-Item -ItemType Directory -Path $stateDir -Force | Out-Null }
$stateFile = Join-Path $stateDir "$sid.json"

$lastNudged = 0
if (Test-Path $stateFile) {
    try { $lastNudged = [int]((Get-Content $stateFile -Raw | ConvertFrom-Json).lastNudged) } catch {}
}
if ($threshold -le $lastNudged) { exit 0 }

@{ lastNudged = $threshold } | ConvertTo-Json | Set-Content -Path $stateFile -Encoding utf8
Write-Output "Session at $turns turns (past the $threshold-turn mark). Marginal cost/turn rises ~3x past 400 turns. Consider /wrap light + a fresh session, unless this is genuinely end-of-leg (then /wrap full)."
exit 0
