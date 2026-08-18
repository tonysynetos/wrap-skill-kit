# Test corpus for wrap-tier-advisor.ps1. Uses a temp git repo + fake transcript so every
# signal is controlled. Run: powershell -NoProfile -File wrap-tier-advisor.test.ps1

$hook = Join-Path $PSScriptRoot 'wrap-tier-advisor.ps1'
$script:failures = 0

# Scratch fixtures
$tmp = Join-Path $env:TEMP ("wta-test-" + [guid]::NewGuid().ToString('N').Substring(0,8))
New-Item -ItemType Directory -Path $tmp | Out-Null
git -C $tmp init -q 2>$null
git -C $tmp commit --allow-empty -q -m "init" 2>$null

# Transcripts live OUTSIDE the repo - untracked files inside it would read as a dirty tree.
$tdir = Join-Path $env:TEMP ("wta-tr-" + [guid]::NewGuid().ToString('N').Substring(0,8))
New-Item -ItemType Directory -Path $tdir | Out-Null
function Make-Transcript($userTurns) {
    $f = Join-Path $tdir "transcript-$userTurns.jsonl"
    $lines = for ($i = 0; $i -lt $userTurns; $i++) { '{"type":"user","n":' + $i + '}' }
    [System.IO.File]::WriteAllLines($f, $lines)
    return $f
}

function Invoke-Case($name, $prompt, $transcript, $expectPattern, $expectSilent = $false) {
    $payload = @{ prompt = $prompt; cwd = $tmp; transcript_path = $transcript } | ConvertTo-Json -Compress
    $result = $payload | powershell -NoProfile -File $hook
    if ($expectSilent) {
        if (-not $result) { Write-Host "PASS  $name" } else { Write-Host "FAIL  $name (expected silence, got output)"; $script:failures++ }
        return
    }
    $ctx = ''
    try { $ctx = ("$result" | ConvertFrom-Json).hookSpecificOutput.additionalContext } catch {}
    if ($ctx -match $expectPattern -and $ctx -match 'Chip mode') { Write-Host "PASS  $name" }
    else { Write-Host "FAIL  $name (pattern '$expectPattern' or standing mandate missing)"; $script:failures++ }
}

$short = Make-Transcript 10
$long  = Make-Transcript 150

# Non-wrap prompts: hook must stay silent
Invoke-Case 'unrelated prompt silent'        'fix the login bug' $short '' $true
Invoke-Case 'prose mentioning wrapper'       'add a wrapper around the API client' $short '' $true

# Clean tree, short session -> light
Invoke-Case 'clean+short -> light'           '/wrap' $short 'Recommended tier: \*\*light\*\*'

# Long session -> full
Invoke-Case '150 turns -> full'              '/wrap' $long 'Recommended tier: \*\*full\*\*'

# Mixed real transcript shapes (tool results land in "user"-typed lines)
$mixedHeavy = Join-Path $tdir 'transcript-mixed-heavy.jsonl'
$ml = @(); for ($i=0; $i -lt 130; $i++) { $ml += '{"type":"user","message":{"content":[{"tool_use_id":"tu_' + $i + '","type":"tool_result"}]}}' }
$ml += '{"type":"user","message":"real question"}'
[System.IO.File]::WriteAllLines($mixedHeavy, $ml)
Invoke-Case 'autonomous heavy (130 tool results, 1 user) -> full' '/wrap' $mixedHeavy 'Recommended tier: \*\*full\*\*.*activity events'
$mixedLight = Join-Path $tdir 'transcript-mixed-light.jsonl'
$ml2 = @(); for ($i=0; $i -lt 30; $i++) { $ml2 += '{"type":"user","message":{"content":[{"tool_use_id":"tu_' + $i + '","type":"tool_result"}]}}' }
$ml2 += '{"type":"user","message":"real question"}'
[System.IO.File]::WriteAllLines($mixedLight, $ml2)
Invoke-Case 'small mixed session -> light'   '/wrap' $mixedLight 'Recommended tier: \*\*light\*\*'

# Dirty tree -> quick
Set-Content -Path (Join-Path $tmp 'dirty.txt') -Value 'x'
Invoke-Case 'dirty tree -> quick'            '/wrap' $short 'Recommended tier: \*\*quick\*\*'
Remove-Item (Join-Path $tmp 'dirty.txt')

# Explicit tier respected
Invoke-Case 'explicit full respected'        '/wrap full' $short "named the tier explicitly \('full'\)"
Invoke-Case 'explicit light respected'       'wrap light please' $short "named the tier explicitly \('light'\)"

# Digest queue add-on (generic docs\HANDOFF.md shape)
New-Item -ItemType Directory -Path (Join-Path $tmp 'docs') | Out-Null
$naLines = @('## Session log (pending digest - newest first)')
$naLines += (1..4 | ForEach-Object { @("### 2026-08-0$_ [pending-digest] - thing $_", "- bullet a", "- bullet b") })
$naLines += @('### 2026-08-05 [digested same-session] - closed thing', '- bullet c', '- bullet d')
[System.IO.File]::WriteAllLines((Join-Path $tmp 'docs\HANDOFF.md'), $naLines)
git -C $tmp add -A 2>$null; git -C $tmp commit -q -m "add handoff" 2>$null
Invoke-Case 'digest queue: 4 pending entries flagged'   '/wrap' $short 'has 4 undigested entries.*also run the digest tier'
$naLines2 = @('## Session log (pending digest - newest first)') + (1..20 | ForEach-Object { @("### 2026-08-01 [digested] - old thing $_", "- bullet") })
[System.IO.File]::WriteAllLines((Join-Path $tmp 'docs\HANDOFF.md'), $naLines2)
git -C $tmp add -A 2>$null; git -C $tmp commit -q -m "handoff2" 2>$null
Invoke-Case 'fully-digested section NOT flagged' '/wrap' $short '^(?!.*also run the digest tier).*Recommended tier'

Remove-Item -Recurse -Force $tmp, $tdir
if ($script:failures -eq 0) { Write-Host "`nALL PASS" } else { Write-Host "`n$($script:failures) FAILURES" }
