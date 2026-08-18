# UserPromptSubmit hook: when the prompt invokes /wrap, compute deterministic session
# signals and inject (a) the recommended wrap tier, (b) an optional chip-mode reminder.
# Companion to wrap-nudge.ps1 (Stop hook: says WHEN to wrap; this one says AT WHICH TIER).
#
# Tier heuristic (first match wins; your explicit tier ALWAYS overrides):
#   digest add-on : pending-digest queue >= 5 entries (if you track one)
#   full          : >= 120 user turns this session, OR >= 7 days since last wrap-tagged commit
#   quick         : uncommitted changes or unpushed commits exist
#   light         : otherwise
# Signals only - the injected text tells the AI to sanity-check against session content
# (memory-worthy events push light->quick->full; numbers can't see those).

$ErrorActionPreference = 'SilentlyContinue'
try { [Console]::InputEncoding = [System.Text.Encoding]::UTF8 } catch {}

$raw = [Console]::In.ReadToEnd()
try { $data = $raw | ConvertFrom-Json } catch { exit 0 }

$prompt = [string]$data.prompt
if (-not $prompt) { exit 0 }
# Fire only on wrap invocations: /wrap, wrap, "wrap full", "run wrap", "wrap up the session"
if ($prompt -notmatch '(?i)^\s*/?wrap\b|^\s*(run|do)\s+/?wrap\b|\bwrap\s+(up\s+)?(the\s+)?session\b') { exit 0 }

# Explicit tier named? Then only inject the mandates, not a recommendation.
$explicitTier = $null
if ($prompt -match '(?i)\bwrap\b.*\b(light|quick|full|digest)\b') { $explicitTier = $Matches[1].ToLower() }

$cwd = [string]$data.cwd
if (-not $cwd) { $cwd = (Get-Location).Path }

# --- Signal 1: session size (transcript line scan, streamed) ---
# Two counts: "user"-typed lines INCLUDE tool results, so the naive count measures ACTIVITY
# (work done) while the strict count measures real user exchanges. Either being high
# justifies a full wrap - autonomous sessions are activity-heavy but turn-light.
$activity = 0; $turns = 0
$tp = [string]$data.transcript_path
if ($tp -and (Test-Path $tp)) {
    foreach ($line in [System.IO.File]::ReadLines($tp)) {
        if ($line -match '"type"\s*:\s*"user"') {
            $activity++
            if ($line -notmatch 'tool_use_id|toolUseResult|"tool_result"') { $turns++ }
        }
    }
}

# --- Signals 2+3: git dirty / unpushed (tolerate non-repo) ---
$dirty = 0; $ahead = 0
try {
    $st = git -C $cwd status --porcelain 2>$null
    if ($st) { $dirty = @($st).Count }
    $ah = git -C $cwd rev-list --count '@{u}..HEAD' 2>$null
    if ($ah -match '^\d+$') { $ahead = [int]$ah }
} catch {}

# --- Signal 4: days since last wrap-tagged commit ---
$daysSinceWrap = -1
try {
    $ct = git -C $cwd log --grep='^wrap' -1 --format=%ct 2>$null
    if ($ct -match '^\d+$') {
        $daysSinceWrap = [int]((([DateTimeOffset]::UtcNow.ToUnixTimeSeconds()) - [long]$ct) / 86400)
    }
} catch {}

# --- Signal 5: pending-digest queue depth (only if you keep one; safe no-op otherwise) ---
# Counts UNDIGESTED entry headers only ('### ... [pending-digest]'), not bullet lines, to
# avoid false positives from a fully-digested section that still has old bullets in it.
$pendingDigest = 0
$na = Join-Path $cwd 'docs\HANDOFF.md'
if (Test-Path $na) {
    foreach ($line in [System.IO.File]::ReadLines($na)) {
        if ($line -match '^###\s.*\[pending-digest\]') { $pendingDigest++ }
    }
}

# --- Decide ---
$reasons = @()
if ($activity -ge 120)               { $reasons += "$activity activity events (>=120)" }
if ($turns -ge 40)                   { $reasons += "$turns real user turns (>=40)" }
if ($daysSinceWrap -ge 7)            { $reasons += "$daysSinceWrap days since last wrap-tagged commit (>=7)" }
$tier = 'light'
if ($reasons.Count -gt 0) { $tier = 'full' }
elseif ($dirty -gt 0 -or $ahead -gt 0) {
    $tier = 'quick'
    if ($dirty -gt 0) { $reasons += "$dirty uncommitted change(s)" }
    if ($ahead -gt 0) { $reasons += "$ahead unpushed commit(s)" }
}
else { $reasons += "clean tree, short session" }
$digestNote = ""
if ($pendingDigest -ge 3) { $digestNote = " Pending-digest queue has $pendingDigest undigested entries (>=3): also run the digest tier this wrap." }

if ($explicitTier) {
    $tierLine = "You named the tier explicitly ('$explicitTier') - use it. (Signals for reference: activity=$activity, turns=$turns, dirty=$dirty, ahead=$ahead, daysSinceWrap=$daysSinceWrap.)$digestNote"
} else {
    $tierLine = "Recommended tier: **$tier** - " + ($reasons -join '; ') + ".$digestNote Sanity-check against session content before committing to it: memory-worthy events or cross-surface changes the numbers can't see push the tier UP (light->quick->full); never down. State the chosen tier and the one-line reason at the start of the wrap."
}

$msg = @"
[wrap-tier-advisor] $tierLine

Standing wrap mandate: if you use a backlog-with-chips skill (this kit's wi-flag, or your own),
run its Chip mode on the actionable open loops of this session + backlog after the wrap's
judgment pass (cap 3, verified cwd only). Closing pressure is the point - a wrap that leaves
loops chipless should say why. No such skill installed -> skip this, the text summary is enough.
"@

$out = @{ hookSpecificOutput = @{ hookEventName = "UserPromptSubmit"; additionalContext = $msg } }
$out | ConvertTo-Json -Depth 5 -Compress
exit 0
