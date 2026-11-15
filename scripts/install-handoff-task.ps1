# Registers (or replaces) the Windows scheduled task "BoardGameHangout Handoff Poll":
# at log on, repeat every 10 minutes indefinitely, run only when the user is logged
# on, catch up a missed start, never start a second instance, battery allowed.
# Run once (no admin needed): powershell -File scripts/install-handoff-task.ps1
# Remove: Unregister-ScheduledTask -TaskName 'BoardGameHangout Handoff Poll' -Confirm:$false
$ErrorActionPreference = 'Stop'
$repo = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
$script = Join-Path $repo 'scripts\handoff-poll.ps1'
$name = 'BoardGameHangout Handoff Poll'

$action = New-ScheduledTaskAction -Execute 'powershell.exe' `
	-Argument "-NoProfile -NonInteractive -WindowStyle Hidden -ExecutionPolicy Bypass -File `"$script`"" `
	-WorkingDirectory $repo
$trigger = New-ScheduledTaskTrigger -AtLogOn -User $env:USERNAME
$rep = (New-ScheduledTaskTrigger -Once -At (Get-Date) -RepetitionInterval (New-TimeSpan -Minutes 10)).Repetition
$trigger.Repetition = $rep
# A log-on trigger only repeats from the next log on; this second trigger (start now, repeat every
# 10 minutes) makes the task live straight away. After a restart the log-on trigger takes over.
$now = New-ScheduledTaskTrigger -Once -At (Get-Date).AddMinutes(1) -RepetitionInterval (New-TimeSpan -Minutes 10)
$settings = New-ScheduledTaskSettingsSet -StartWhenAvailable -MultipleInstances IgnoreNew `
	-AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -ExecutionTimeLimit (New-TimeSpan -Hours 2)
$principal = New-ScheduledTaskPrincipal -UserId "$env:USERDOMAIN\$env:USERNAME" -LogonType Interactive -RunLevel Limited

Register-ScheduledTask -TaskName $name -Action $action -Trigger @($trigger, $now) -Settings $settings -Principal $principal `
	-Description 'Polls Trello for Dev Pulse handoff cards (label For Game Project) and runs one headless Product owner session per card. Plain REST check, no model use when nothing is open.' -Force | Out-Null
Get-ScheduledTask -TaskName $name | Select-Object TaskName, State
