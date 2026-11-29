$ErrorActionPreference = 'Stop'
Import-Module (Join-Path $PSScriptRoot '..' 'FirstResponse' 'FirstResponse.psd1') -Force
$script:fail = 0
function Check([string]$name, [bool]$ok) { if ($ok) { "ok   $name" } else { "FAIL $name"; $script:fail++ } }
function ThrowsMatch([scriptblock]$b, [string]$pattern) { try { & $b | Out-Null; $false } catch { $_.Exception.Message -match $pattern } }
$csv = Join-Path $PSScriptRoot '..' 'sample.csv'
$tmp = [System.IO.Path]::GetTempPath()
$f = Join-Path $tmp 'fr_t.csv'
$now = '2026-01-15 12:00'

# README example (hand-checked), SLA 4 hours, now 2026-01-15 12:00.
# Answered minutes: a1 30, a2 180, a3 240 (equal to the SLA, so within), a4 390, a5 720, a6 20.
#   within SLA: a1 a2 a3 a6 = 4; late: a4 a5 = 2.
# Sorted minutes: 20, 30, 180, 240, 390, 720 (n = 6). Median = (180 + 240) / 2 = 210 min = 3.5 h.
#   p90 rank = ceil(0.9 * 6) = ceil(5.4) = 6 -> 720 min = 12.0 h. Longest 12.0 h.
# Unanswered minutes waiting at 12:00: w1 180 (3.0 h), w2 240 (4.0 h, equal to the SLA so waiting),
#   w3 1080 (18.0 h), w4 300 (5.0 h), w5 3060 (2026-01-13 09:00 to 2026-01-15 12:00 = 51.0 h), w6 30 (0.5 h).
#   waiting: w1 w2 w6 = 3; waiting - breached: w3 w4 w5 = 3.
# Shares of 12 items: 4/12 = 33.3, 2/12 = 16.7, 3/12 = 25.0, 3/12 = 25.0.
$o = @(Get-FirstResponse -Path $csv -Now $now -Quiet)
Check 'four states in order' ($o.Count -eq 4 -and $o[0].State -eq 'within SLA' -and $o[1].State -eq 'late' -and $o[2].State -eq 'waiting' -and $o[3].State -eq 'waiting - breached')
Check 'counts 4 2 3 3' ($o[0].Items -eq 4 -and $o[1].Items -eq 2 -and $o[2].Items -eq 3 -and $o[3].Items -eq 3)
Check 'shares 33.3 16.7 25.0 25.0' ($o[0].ShareText -eq '33.3%' -and $o[1].ShareText -eq '16.7%' -and $o[2].ShareText -eq '25.0%' -and $o[3].ShareText -eq '25.0%')
$a = $o[0].Answered
Check 'answered 6, median 3.5, p90 12.0, longest 12.0' ($a.Count -eq 6 -and $a.MedianHours -eq 3.5 -and $a.P90Hours -eq 12.0 -and $a.LongestHours -eq 12.0)
$u = $o[0].Unanswered
Check 'six unanswered, oldest first' ($u.Count -eq 6 -and (($u | ForEach-Object ItemId) -join ',') -eq 'w5,w3,w4,w2,w1,w6')
Check 'hours waiting 51.0 18.0 5.0 4.0 3.0 0.5' ((($u | ForEach-Object { $_.HoursWaiting.ToString('0.0', [cultureinfo]::InvariantCulture) }) -join ',') -eq '51.0,18.0,5.0,4.0,3.0,0.5')
Check 'report lines' ($o[0].Report -match 'Answered: 6\. Median 3\.5 hours, p90 12\.0 hours, longest 12\.0 hours' -and $o[0].Report -match 'waiting - breached\s+3\s+25\.0%')
$said = (Get-FirstResponse -Path $csv -Now $now *>&1 | Out-String)
Check 'text written to the console without -Quiet' ($said -match 'Items: 12')

# A different SLA moves the boundary: 0.5 hours makes only a1 (30 min) and a6 (20 min) within; a1 equals the limit
$o2 = @(Get-FirstResponse -Path $csv -Now $now -SlaHours 0.5 -Quiet)
Check 'SlaHours 0.5: within 2, late 4' ($o2[0].Items -eq 2 -and $o2[1].Items -eq 4)
Check 'SlaHours 0.5: w6 (30 min) still waiting, others breached' ($o2[2].Items -eq 1 -and $o2[3].Items -eq 5)

# Odd count median, p90 on 10 answered, nothing answered, more than 10 unanswered
"item_id,received_at,responded_at`nx1,2026-01-10 09:00,2026-01-10 10:00`nx2,2026-01-10 09:00,2026-01-10 11:00`nx3,2026-01-10 09:00,2026-01-10 13:00" | Set-Content $f
$p = @(Get-FirstResponse -Path $f -Now $now -Quiet)
Check 'odd count median is the middle value (2.0)' ($p[0].Answered.MedianHours -eq 2.0 -and $p[0].Answered.P90Hours -eq 4.0)
$rows = 1..10 | ForEach-Object { "y$_,2026-01-10 09:00,2026-01-10 $('{0:00}' -f (9 + $_)):00" }
("item_id,received_at,responded_at`n" + ($rows -join "`n")) | Set-Content $f
$p = @(Get-FirstResponse -Path $f -Now $now -Quiet)
# hours 1..10: median (5 + 6) / 2 = 5.5; p90 rank ceil(9.0) = 9 -> 9.0
Check 'ten answered: median 5.5, p90 9.0 (rank 9), longest 10.0' ($p[0].Answered.MedianHours -eq 5.5 -and $p[0].Answered.P90Hours -eq 9.0 -and $p[0].Answered.LongestHours -eq 10.0)
$rows = 1..12 | ForEach-Object { 'z{0:00},2026-01-15 {1:00}:00,' -f $_, ($_ % 12) }
("item_id,received_at,responded_at`n" + ($rows -join "`n")) | Set-Content $f
$p = @(Get-FirstResponse -Path $f -Now $now -Quiet)
Check 'nothing answered: Answered is null, report says none' ($null -eq $p[0].Answered -and $p[0].Report -match 'Answered: none')
Check 'only the first 10 unanswered are listed' ($p[0].Unanswered.Count -eq 10 -and $p[0].Report -match 'Unanswered: 12 \(first 10 shown, oldest first\)')

# Errors
$hdr = "item_id,received_at,responded_at`n"
"${hdr}a,2026-01-14 09:00,2026-01-14 09:30`na,2026-01-14 10:00," | Set-Content $f
Check 'duplicate item_id named' (ThrowsMatch { Get-FirstResponse -Path $f -Now $now -Quiet } "row 2: duplicate item_id 'a'")
"${hdr}a,2026-01-14 09:00,2026-01-14 09:30`nb,2026-13-14 10:00," | Set-Content $f
Check 'bad received_at names the row' (ThrowsMatch { Get-FirstResponse -Path $f -Now $now -Quiet } "row 2: bad received_at '2026-13-14 10:00'")
"${hdr}a,2026-01-14 09:00,tomorrow" | Set-Content $f
Check 'bad responded_at names the row' (ThrowsMatch { Get-FirstResponse -Path $f -Now $now -Quiet } "row 1: bad responded_at 'tomorrow'")
"${hdr}a,2026-01-14 09:00,2026-01-14 08:00" | Set-Content $f
Check 'responded before received' (ThrowsMatch { Get-FirstResponse -Path $f -Now $now -Quiet } 'row 1: responded_at .* is before received_at')
"${hdr}a,2026-01-14 09:00,2026-01-16 08:00" | Set-Content $f
Check 'responded after -Now' (ThrowsMatch { Get-FirstResponse -Path $f -Now $now -Quiet } 'row 1: responded_at .* is after -Now')
"${hdr}a,2026-01-16 09:00," | Set-Content $f
Check 'received after -Now' (ThrowsMatch { Get-FirstResponse -Path $f -Now $now -Quiet } 'row 1: received_at .* is after -Now')
"${hdr}a,2026-01-14 09:00," | Set-Content $f
Check 'bad -Now' (ThrowsMatch { Get-FirstResponse -Path $f -Now '2026-01-15' -Quiet } "bad -Now '2026-01-15'")
Check 'SlaHours 0 rejected' (ThrowsMatch { Get-FirstResponse -Path $f -Now $now -SlaHours 0 -Quiet } 'SlaHours must be greater than 0')
"item_id,received_at`na,2026-01-14 09:00" | Set-Content $f
Check 'missing column named' (ThrowsMatch { Get-FirstResponse -Path $f -Now $now -Quiet } 'missing column: responded_at')
"item_id,received_at,responded_at" | Set-Content $f
Check 'header only rejected' (ThrowsMatch { Get-FirstResponse -Path $f -Now $now -Quiet } 'no data rows')
"${hdr}  ,2026-01-14 09:00," | Set-Content $f
Check 'empty item_id names the row' (ThrowsMatch { Get-FirstResponse -Path $f -Now $now -Quiet } 'row 1: empty item_id')
Check 'missing file rejected' (ThrowsMatch { Get-FirstResponse -Path (Join-Path $tmp 'fr_nope.csv') -Now $now -Quiet } 'file not found')

# Missing -Now and a bad file exit non-zero in a fresh shell
$pw = (Get-Process -Id $PID).Path
$mod = Join-Path $PSScriptRoot '..' 'FirstResponse'
& $pw -NoProfile -NonInteractive -Command "Import-Module '$mod'; Get-FirstResponse -Path '$csv' -Quiet" 2>$null | Out-Null
Check 'missing -Now exits non-zero' ($LASTEXITCODE -ne 0)
& $pw -NoProfile -NonInteractive -Command "Import-Module '$mod'; Get-FirstResponse -Path '$csv' -Now '2026-01-15 12:00' -SlaHours -1 | Out-Null" 2>$null | Out-Null
Check 'an error exits non-zero' ($LASTEXITCODE -ne 0)
Remove-Item $f
if ($script:fail) { exit 1 }
