$veeamserv = Get-Service | Select Name,Status | Where {$_.Name -like "*Veeam*" -and $_.Status -like "*Running*" -and $_.Name -notlike "*SQL*"}
$veeamserv | Write-Output | ft

$veeamserv | ForEach-Object {
    
    $srv = $_.Name
    Stop-Service -Name $srv -Confirm:$false -Force

    }

$afteraction = Get-Service | Select Name,Status | Where {$_.Name -like "*Veeam*" -and $_.Name -notlike "*SQL*"}
$afteraction | Write-Output | ft
