# Sets every Roblox Studio process to BelowNormal priority and prints what it read back
# (rig phase P4, R-0054: Daniel games on the same machine). Studio's playtest runs inside the Studio process; re-run after
# each playtest start anyway and read the answer. It never touches a window, the mouse or the keyboard.
#   powershell -NoProfile -File scripts/rig/priority.ps1            set and read back
#   powershell -NoProfile -File scripts/rig/priority.ps1 -Reset     put them back to Normal (only if you set them)
param([switch]$Reset)

$target = if ($Reset) { "Normal" } else { "BelowNormal" }
# Studio only: a RobloxPlayerBeta process is a game Daniel may be playing, never lower that one.
$names = @("RobloxStudioBeta")
$found = 0
foreach ($name in $names) {
    foreach ($p in (Get-Process -Name $name -ErrorAction SilentlyContinue)) {
        try {
            $p.PriorityClass = [System.Diagnostics.ProcessPriorityClass]$target
            $p.Refresh()
            $ok = ($p.PriorityClass.ToString() -eq $target)
            Write-Output ("{0} pid {1}: {2}{3}" -f $p.ProcessName, $p.Id, $p.PriorityClass, $(if ($ok) { "" } else { " (WANTED $target)" }))
            $found++
        } catch {
            Write-Output ("{0} pid {1}: could not set ({2})" -f $p.ProcessName, $p.Id, $_.Exception.Message)
        }
    }
}
if ($found -eq 0) { Write-Output "no Roblox process running" }
