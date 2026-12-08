$veeamserv = Get-Service | Select Name,Status | Where {$_.Name -like "*Veeam*" -and $_.Status -like "*Stopped*" -and $_.Name -notlike "*SQL*"}
$veeamserv | Write-Output | ft

$veeamserv | ForEach-Object {
    
    $srv = $_.Name
    Start-Service -Name $srv -Confirm:$false

    }

$afteraction = Get-Service | Select Name,Status | Where {$_.Name -like "*Veeam*" -and $_.Name -notlike "*SQL*"}
$afteraction | Write-Output | ft
