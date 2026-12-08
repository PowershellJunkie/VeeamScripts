# ==========================================
# Veeam Backup Log Cleanup
# PowerShell 5.1 Compatible
# ==========================================

# ==========================================
# Configuration
# ==========================================

$CleanupPath      = "C:\ProgramData\Veeam\Backup"
$LogDirectory     = "C:\Scripts\Logs"

# Backup file retention (days)
# Set to 0 to delete all files regardless of age
$RetentionDays    = 7

# Cleanup script log retention (days)
$LogRetentionDays = 30

# Daily log filename
$LogDate = Get-Date -Format "yyyy-MM-dd"
$LogFile = Join-Path $LogDirectory "Veeam_Cleanup_$LogDate.log"

# ==========================================
# Initialize Logging
# ==========================================

if (-not (Test-Path -LiteralPath $LogDirectory)) {
    New-Item -Path $LogDirectory -ItemType Directory -Force |
        Out-Null
}

function Write-Log {
    param(
        [string]$Message,
        [string]$Level = "INFO"
    )

    $Timestamp = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
    $LogEntry = "$Timestamp [$Level] $Message"

    Add-Content -LiteralPath $LogFile -Value $LogEntry
}

# ==========================================
# Start Cleanup
# ==========================================

$Deleted = 0
$Skipped = 0
$Errors  = 0

Write-Log "=========================================="
Write-Log "Starting Veeam backup cleanup"
Write-Log "Cleanup Path: $CleanupPath"
Write-Log "Retention Days: $RetentionDays"
Write-Log "Log Retention Days: $LogRetentionDays"

# ==========================================
# Validate Cleanup Directory
# ==========================================

if (-not (Test-Path -LiteralPath $CleanupPath -PathType Container)) {
    Write-Log "Cleanup directory does not exist: $CleanupPath" "ERROR"
    exit 1
}

$CutoffDate = (Get-Date).AddDays(-$RetentionDays)

# ==========================================
# Process Veeam Backup Files
# ==========================================

Get-ChildItem -LiteralPath $CleanupPath `
    -File `
    -Recurse `
    -Force `
    -ErrorAction SilentlyContinue |
Where-Object {
    $RetentionDays -eq 0 -or
    $_.LastWriteTime -lt $CutoffDate
} |
ForEach-Object {

    $FilePath = $_.FullName

    try {

        Remove-Item -LiteralPath $FilePath `
            -Force `
            -ErrorAction Stop

        $Deleted++

        Write-Log "DELETED: $FilePath"

    }
    catch [System.IO.IOException] {

        $Skipped++

        Write-Log "SKIPPED (File in use or IO error): $FilePath" "WARNING"

    }
    catch [System.UnauthorizedAccessException] {

        $Skipped++

        Write-Log "SKIPPED (Access denied): $FilePath" "WARNING"

    }
    catch {

        $Errors++

        Write-Log "ERROR deleting ${FilePath}: $($_.Exception.Message)" "ERROR"

    }

}

# ==========================================
# Cleanup Old Script Log Files
# ==========================================

Write-Log "Starting cleanup of old script log files"

$LogCutoffDate = (Get-Date).AddDays(-$LogRetentionDays)

$OldLogsDeleted = 0
$OldLogsSkipped = 0

Get-ChildItem -LiteralPath $LogDirectory `
    -Filter "Veeam_Cleanup_*.log" `
    -File `
    -ErrorAction SilentlyContinue |
Where-Object {
    $_.LastWriteTime -lt $LogCutoffDate -and
    $_.FullName -ne $LogFile
} |
ForEach-Object {

    $OldLogPath = $_.FullName

    try {

        Remove-Item -LiteralPath $OldLogPath `
            -Force `
            -ErrorAction Stop

        $OldLogsDeleted++

        Write-Log "DELETED OLD LOG: $OldLogPath"

    }
    catch {

        $OldLogsSkipped++

        Write-Log "SKIPPED OLD LOG: ${OldLogPath} - $($_.Exception.Message)" "WARNING"

    }

}

# ==========================================
# Summary
# ==========================================

Write-Log "------------------------------------------"
Write-Log "Veeam cleanup completed"
Write-Log "Backup Files Deleted: $Deleted"
Write-Log "Backup Files Skipped: $Skipped"
Write-Log "Backup File Errors: $Errors"
Write-Log "Old Script Logs Deleted: $OldLogsDeleted"
Write-Log "Old Script Logs Skipped: $OldLogsSkipped"
Write-Log "=========================================="
