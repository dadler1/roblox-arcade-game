# Shared helpers for the Dev Pulse handoff check (scripts/hooks/handoff-check.ps1)
# and the poller (scripts/handoff-poll.ps1). Dot-source this file.
#
# Read-only Trello REST. Keys come from Windows user environment variables
# TRELLO_KEY, TRELLO_TOKEN_READ (check, poll) and TRELLO_TOKEN_WRITE (poll
# comments only). They are never printed, logged or committed, and go in an
# Authorization header, not in the URL.

$script:BoardId = '6ae29cf4c78dfc73c3e11d9a'
$script:LabelForGame = '6af9984a0354804c010f621e'    # "For Game Project"
$script:LabelPickedUp = '6af998586986e0e552a209c5'   # "Game picked up"

function Get-TrelloEnv([string]$Name) {
	$v = [Environment]::GetEnvironmentVariable($Name, 'Process')
	if (-not $v) { $v = [Environment]::GetEnvironmentVariable($Name, 'User') }
	return $v
}

function Get-TrelloHeaders([string]$TokenName) {
	$key = Get-TrelloEnv 'TRELLO_KEY'
	$tok = Get-TrelloEnv $TokenName
	if (-not $key -or -not $tok) { return $null }
	return @{ Authorization = "OAuth oauth_consumer_key=`"$key`", oauth_token=`"$tok`"" }
}

# Cards with the handoff label and without the picked-up label, oldest first.
# $CardsJson (a file path) replaces the Trello call, for tests.
# Returns $null when Trello cannot be read (no credentials, network error).
function Get-OpenHandoffs([string]$CardsJson) {
	try {
		if ($CardsJson) {
			$cards = Get-Content -LiteralPath $CardsJson -Raw -Encoding UTF8 | ConvertFrom-Json
		} else {
			$h = Get-TrelloHeaders 'TRELLO_TOKEN_READ'
			if (-not $h) { return $null }
			$url = "https://api.trello.com/1/boards/$($script:BoardId)/cards?filter=open&fields=name,idLabels,shortLink,idShort,desc"
			$cards = Invoke-RestMethod -Uri $url -Headers $h -Method Get -TimeoutSec 5
		}
		$open = @($cards | Where-Object {
			($_.idLabels -contains $script:LabelForGame) -and -not ($_.idLabels -contains $script:LabelPickedUp)
		})
		# The first 8 hex digits of a Trello id are its creation time: sort oldest first.
		# the comma keeps a one-card result an array (PowerShell 5.1 unrolls it otherwise)
		return , @($open | Sort-Object { [Convert]::ToInt64($_.id.Substring(0, 8), 16) })
	} catch {
		return $null
	}
}

function Format-Safe([string]$s, [int]$max) {
	if (-not $s) { return '' }
	$t = ($s -replace '[\x00-\x1f\x7f]', ' ').Trim()
	if ($t.Length -gt $max) { $t = $t.Substring(0, $max) + '...' }
	return $t
}

function Add-TrelloComment([string]$CardId, [string]$Text) {
	$h = Get-TrelloHeaders 'TRELLO_TOKEN_WRITE'
	if (-not $h) { throw 'no TRELLO_KEY / TRELLO_TOKEN_WRITE' }
	$url = "https://api.trello.com/1/cards/$CardId/actions/comments"
	Invoke-RestMethod -Uri $url -Headers $h -Method Post -Body @{ text = $Text } -TimeoutSec 15 | Out-Null
}
