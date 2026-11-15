# Claude Code hook (UserPromptSubmit and SessionStart): prints one line when a
# Dev Pulse handoff card is waiting for the game side, nothing otherwise.
# Read-only Trello call, cached for 3 minutes, never fails the prompt.
# Test: powershell -File scripts/hooks/handoff-check.ps1 -CardsJson <file>
param([string]$CardsJson)
$ErrorActionPreference = 'Stop'
try {
	# The headless poller's own session already holds its card: say nothing there.
	if ($env:HANDOFF_POLL_RUN) { exit 0 }
	. (Join-Path $PSScriptRoot '..\handoff-lib.ps1')

	$cache = Join-Path $env:TEMP 'bgh-handoff-check.cache'
	if (-not $CardsJson -and (Test-Path -LiteralPath $cache)) {
		$age = (Get-Date) - (Get-Item -LiteralPath $cache).LastWriteTime
		if ($age.TotalSeconds -lt 180) {
			$line = Get-Content -LiteralPath $cache -Raw -Encoding UTF8
			if ($line -and $line.Trim()) { Write-Output $line.TrimEnd() }
			exit 0
		}
	}

	$open = Get-OpenHandoffs $CardsJson
	if ($null -eq $open) { exit 0 }   # unreadable: say nothing, try again next time
	$line = ''
	if ($open.Count -gt 0) {
		$parts = foreach ($c in $open) {
			'#{0} {1} (https://trello.com/c/{2})' -f $c.idShort, (Format-Safe $c.name 90), $c.shortLink
		}
		$line = 'Handoffs waiting on the game side: ' + ($parts -join '; ') +
			'. Handle them under the Product owner''s rules (docs/workflow.md, "Handoffs from Dev Pulse"); comment [Game] picked up first.'
	}
	if (-not $CardsJson) { Set-Content -LiteralPath $cache -Value $line -Encoding UTF8 }
	if ($line) { Write-Output $line }
} catch {
	# never fail the prompt
}
exit 0
