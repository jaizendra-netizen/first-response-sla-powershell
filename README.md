# FirstResponse

PowerShell module. Give it a CSV of items with the time each one was received and, when there is one, the time it was answered, and it shows how many were answered within your target, how many were late, how many are still waiting, and how long the answered ones took. It reads one file you give it, looks nothing up and never sends anything.

Part of the [OneGTMLab](https://www.onegtmlab.dev) free GTM tools. Background on the idea: [Reply.io vs Woodpecker](https://www.onegtmlab.dev/tool-directory/compare/reply-vs-woodpecker).

## Install

```
Install-Module FirstResponse
```

## Use

The CSV has three columns: item_id, received_at and responded_at, with date-times as yyyy-MM-dd HH:mm. responded_at is empty when there is no response yet. All times are read as one and the same time zone and there is no business-hours logic: hours are plain clock hours. The tool never reads the clock; -Now (required, yyyy-MM-dd HH:mm) is the moment the file was taken. -SlaHours is the target response time in hours, set by you (default 4, must be above 0). Response time in hours = responded_at minus received_at, shown with 1 decimal (rounded half up). States: within SLA (answered, response time at most SlaHours), late (answered, over SlaHours), waiting (no response, Now minus received at most SlaHours) and waiting - breached (no response and over SlaHours). Each state is shown with its item count and share of all items (1 decimal). For the answered items it shows the median (the mean of the two middle values for an even count), the p90 (nearest rank: the ceil(0.9 * n)-th smallest) and the longest, in hours. The first 10 unanswered items are listed oldest first with the hours waiting. The tool does not decide what your target should be and does not look at what the items say. Errors (missing file, missing column, no data rows, empty or duplicate item_id, a bad date-time with its data row number, a response before the receive time, a response or receive time after -Now, a bad -Now, SlaHours of 0 or less) throw a clear message and exit non-zero. Get-FirstResponse writes this text to the console and returns one object per state; each carries Answered, Unanswered (up to 10) and Report. Add -Quiet to skip the console text.

```
$ pwsh -NoProfile -Command "Import-Module ./FirstResponse; Get-FirstResponse -Path sample.csv -Now '2026-01-15 12:00' | Out-Null"
Items: 12 (now 2026-01-15 12:00, SLA 4 hours)

state                items   share
within SLA               4   33.3%
late                     2   16.7%
waiting                  3   25.0%
waiting - breached       3   25.0%

Answered: 6. Median 3.5 hours, p90 12.0 hours, longest 12.0 hours

Unanswered: 6 (first 6 shown, oldest first)
w5  received 2026-01-13 09:00  waiting 51.0 hours
w3  received 2026-01-14 18:00  waiting 18.0 hours
w4  received 2026-01-15 07:00  waiting 5.0 hours
w2  received 2026-01-15 08:00  waiting 4.0 hours
w1  received 2026-01-15 09:00  waiting 3.0 hours
w6  received 2026-01-15 11:30  waiting 0.5 hours
```

## Test

```
pwsh -NoProfile -File tests/Test-FirstResponse.ps1
```

Offline, no network calls, no dependencies beyond the language runtime. MIT licensed.
