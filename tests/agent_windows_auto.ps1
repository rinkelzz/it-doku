<#
  CI (Windows): Agent einrichten, stuendliche Aufgabe pruefen, Umstellung einer alten Aufgabe (taeglich, -Run) pruefen,
  zweimal -Auto laufen lassen. Aufruf ueber tests/agent_e2e.py (setzt {url} und {token}).
#>
param([string]$Url, [string]$Token)
$ErrorActionPreference = 'Stop'
$src = Join-Path $PSScriptRoot '..\app\agent\itdoku-agent.ps1'
$inst = Join-Path $env:ProgramData 'ITDoku\itdoku-agent.ps1'
$ps = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File')

function Test-Task([string]$When) {
  $t = Get-ScheduledTask -TaskName 'ITDoku Agent'
  if ("$($t.Actions[0].Arguments)" -notmatch '\s-Auto\b') { Write-Host "$When : Aufgabe ohne -Auto: $($t.Actions[0].Arguments)"; exit 11 }
  if (-not ($t.Triggers | Where-Object { $_.Repetition.Interval -eq 'PT1H' })) { Write-Host "$When : kein stuendlicher Ausloeser"; exit 12 }
  if (-not ($t.Triggers | Where-Object { $_.CimClass.CimClassName -eq 'MSFT_TaskBootTrigger' })) { Write-Host "$When : kein Start-Ausloeser"; exit 13 }
  Write-Host "$When : Aufgabe OK"
}

& powershell.exe @ps $src -Install -Url $Url -Token $Token -AllowHttp -SkipUpdateSearch
if ($LASTEXITCODE) { exit 10 }
Test-Task 'Nach -Install'
if (-not (Test-Path (Join-Path $env:ProgramData 'ITDoku\state.txt'))) { Write-Host 'state.txt fehlt'; exit 14 }

# Wie von Agent 1.5 eingerichtet: taeglich, mit -Run
$old = New-ScheduledTaskAction -Execute 'powershell.exe' -Argument "-NoProfile -ExecutionPolicy Bypass -File `"$inst`" -Run"
Set-ScheduledTask -TaskName 'ITDoku Agent' -Action $old -Trigger (New-ScheduledTaskTrigger -Daily -At 9am) | Out-Null

& powershell.exe @ps $inst -Auto -SkipUpdateSearch
if ($LASTEXITCODE) { exit 15 }
Test-Task 'Nach Umstellung'

# Direkt danach: nichts faellig (Ausgabe nur zur Ansicht, Dienste koennen sich auf dem Runner aendern)
& powershell.exe @ps $inst -Auto -SkipUpdateSearch
if ($LASTEXITCODE) { exit 16 }

& powershell.exe @ps $inst -Uninstall
exit 0
