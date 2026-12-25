# BHAVIN REPAIR + ANTIVIRUS TOOL (PowerShell)
# Run as Administrator
#Requires -RunAsAdministrator
$ErrorActionPreference = 'SilentlyContinue'
$TS = Get-Date -Format 'yyyyMMdd_HHmmss'
$BK = Join-Path $PSScriptRoot "RepairBackup_$TS"
$LOG = Join-Path $PSScriptRoot "RepairLog_$TS.txt"
New-Item -ItemType Directory -Path $BK -Force | Out-Null
"Repair log started $TS" | Out-File $LOG
$MPC = "$env:ProgramFiles\Windows Defender\MpCmdRun.exe"
if (-not (Test-Path $MPC)) { $MPC = "${env:ProgramFiles(x86)}\Windows Defender\MpCmdRun.exe" }

function Menu {
    Clear-Host
    Write-Host "==============================================================="
    Write-Host "  BHAVIN REPAIR + ANTIVIRUS TOOL"
    Write-Host "  Backups: $BK"
    Write-Host "==============================================================="
    Write-Host "  REPAIR: 1 USB fix  2 autorun  3 policies  4 assoc  5 explorer"
    Write-Host "          6 hosts  7 startup  8 sfc  9 net  A all"
    Write-Host "  AV:     B quick  C full  D custom  E update  F threats"
    Write-Host "          G remove file  H offline scan"
    Write-Host "  0 exit"
    $c = Read-Host "Choose"
    switch ($c.ToUpper()) {
        '1' { UsbFix }
        '2' { Autorun }
        '3' { Policies }
        '4' { Assoc }
        '5' { Explorer }
        '6' { Hosts }
        '7' { Startup }
        '8' { Sfc }
        '9' { Net }
        'A' { All }
        'B' { QScan }
        'C' { FScan }
        'D' { CScan }
        'E' { Upd }
        'F' { Threats }
        'G' { Quar }
        'H' { Offline }
        '0' { exit }
        default { Menu }
    }
}

function UsbFix {
    $drv = (Read-Host "Drive letter (e.g. E)").Substring(0,1).ToUpper()
    if ($drv -eq $env:SystemDrive.TrimEnd(':')) { Write-Host "Refusing system drive."; pause; return }
    if (-not (Test-Path "$drv`:\")) { Write-Host "Not found."; pause; return }
    attrib -s -h -r "$drv`:\*" /s /d 2>$null
    "[USB] attrs cleared" | Add-Content $LOG
    if (Test-Path "$drv`:\autorun.inf") {
        attrib -s -h -r "$drv`:\autorun.inf" 2>$null
        Move-Item "$drv`:\autorun.inf" "$BK\autorun_$drv.inf.bak" -Force
        Write-Host "autorun removed"
    }
    Write-Host "Root .lnk files:"; Get-ChildItem "$drv`:\" -Filter *.lnk -ErrorAction SilentlyContinue | Select-Object -ExpandProperty Name
    $dl = Read-Host "Delete root .lnk? [Y/N]"
    if ($dl -eq 'Y') { Remove-Item "$drv`:\*.lnk" -Force 2>$null; Write-Host "deleted" }
    Write-Host "Root executables:"; Get-ChildItem "$drv`:\" -Include *.exe,*.scr,*.vbs,*.js,*.bat -ErrorAction SilentlyContinue | Select-Object -ExpandProperty Name
    pause
}

function Autorun {
    foreach ($d in 'C'..'Z') {
        if (Test-Path "$d`:\autorun.inf") {
            attrib -s -h -r "$d`:\autorun.inf" 2>$null
            Move-Item "$d`:\autorun.inf" "$BK\autorun_$d.inf.bak" -Force
            Write-Host "removed $d`:\autorun.inf"
        }
    }
    reg add "HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\Explorer" /v NoDriveTypeAutoRun /t REG_DWORD /d 255 /f 2>$null | Out-Null
    "[AUTORUN] done" | Add-Content $LOG
    pause
}

function Policies {
    foreach ($r in 'HKCU','HKLM') {
        foreach ($v in 'DisableTaskMgr','DisableRegistryTools','DisableCMD') {
            reg delete "$r\Software\Microsoft\Windows\CurrentVersion\Policies\System" /v $v /f 2>$null | Out-Null
        }
        foreach ($v in 'NoFolderOptions','NoRun','NoControlPanel','NoViewContextMenu') {
            reg delete "$r\Software\Microsoft\Windows\CurrentVersion\Policies\Explorer" /v $v /f 2>$null | Out-Null
        }
    }
    reg delete "HKCU\Software\Policies\Microsoft\Windows\System" /v DisableCMD /f 2>$null | Out-Null
    reg delete "HKLM\SOFTWARE\Policies\Microsoft\Windows\System" /v DisableCMD /f 2>$null | Out-Null
    "Policies restored." | Add-Content $LOG
    Write-Host "Policies restored."
}

function Assoc {
    reg add "HKLM\SOFTWARE\Classes\.exe" /ve /t REG_SZ /d "exefile" /f 2>$null | Out-Null
    reg add "HKLM\SOFTWARE\Classes\exefile\shell\open\command" /ve /t REG_SZ /d '"%1" %*' /f 2>$null | Out-Null
    reg add "HKLM\SOFTWARE\Classes\.lnk" /ve /t REG_SZ /d "lnkfile" /f 2>$null | Out-Null
    reg add "HKLM\SOFTWARE\Classes\.bat" /ve /t REG_SZ /d "batfile" /f 2>$null | Out-Null
    reg add "HKLM\SOFTWARE\Classes\batfile\shell\open\command" /ve /t REG_SZ /d '"%1" %*' /f 2>$null | Out-Null
    reg add "HKLM\SOFTWARE\Classes\.cmd" /ve /t REG_SZ /d "cmdfile" /f 2>$null | Out-Null
    reg add "HKLM\SOFTWARE\Classes\cmdfile\shell\open\command" /ve /t REG_SZ /d '"%1" %*' /f 2>$null | Out-Null
    reg add "HKLM\SOFTWARE\Classes\.com" /ve /t REG_SZ /d "comfile" /f 2>$null | Out-Null
    reg add "HKLM\SOFTWARE\Classes\comfile\shell\open\command" /ve /t REG_SZ /d '"%1" %*' /f 2>$null | Out-Null
    foreach ($e in '.exe','.lnk','.bat','.cmd','.com') {
        reg delete "HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\FileExts\$e\UserChoice" /f 2>$null | Out-Null
    }
    "Associations restored." | Add-Content $LOG
    Write-Host "Associations restored."
    pause
}

function Explorer {
    $adv = "HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced"
    reg add $adv /v Hidden /t REG_DWORD /d 1 /f 2>$null | Out-Null
    reg add $adv /v HideFileExt /t REG_DWORD /d 0 /f 2>$null | Out-Null
    reg add $adv /v ShowSuperHidden /t REG_DWORD /d 1 /f 2>$null | Out-Null
    "Explorer updated." | Add-Content $LOG
    Write-Host "Explorer updated."
    pause
}

function Hosts {
    $hf = "$env:SystemRoot\System32\drivers\etc\hosts"
    attrib -r -s -h $hf 2>$null
    Copy-Item $hf "$BK\hosts.bak" -Force
    "# Copyright (c) 1993-2009 Microsoft Corp.`n127.0.0.1 localhost" | Out-File $hf -Encoding ASCII
    "hosts reset." | Add-Content $LOG
    Write-Host "hosts reset."
    pause
}

function Startup {
    reg query "HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Run" 2>$null
    reg query "HKCU\Software\Microsoft\Windows\CurrentVersion\Run" 2>$null
    reg query "HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Winlogon" /v Shell 2>$null
    reg query "HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Winlogon" /v Userinit 2>$null
    $wy = Read-Host "Reset Winlogon? [Y/N]"
    if ($wy -eq 'Y') {
        reg add "HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Winlogon" /v Shell /t REG_SZ /d "explorer.exe" /f 2>$null | Out-Null
        reg add "HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Winlogon" /v Userinit /t REG_SZ /d "$env:SystemRoot\system32\userinit.exe," /f 2>$null | Out-Null
        Write-Host "Winlogon reset."
    }
    pause
}

function Sfc { sfc /scannow; "[SFC] done" | Add-Content $LOG; pause }
function Net { netsh winsock reset; netsh int ip reset; ipconfig /flushdns; "[NET] done" | Add-Content $LOG; pause }

function All {
    Policies; Assoc; Explorer
    Write-Host "All repairs done. Restart PC."
    pause
}

function QScan {
    if (-not (Test-Path $MPC)) { Write-Host "No Defender."; pause; return }
    & $MPC -Scan -ScanType 1
    "[AV] quick done" | Add-Content $LOG
    pause
}
function FScan {
    if (-not (Test-Path $MPC)) { Write-Host "No Defender."; pause; return }
    & $MPC -Scan -ScanType 2
    "[AV] full done" | Add-Content $LOG
    pause
}
function CScan {
    if (-not (Test-Path $MPC)) { Write-Host "No Defender."; pause; return }
    $tgt = Read-Host "Path to scan"
    if (-not (Test-Path $tgt)) { Write-Host "Not found."; pause; return }
    & $MPC -Scan -ScanType 3 -File $tgt
    "[AV] custom $tgt done" | Add-Content $LOG
    pause
}
function Upd {
    if (-not (Test-Path $MPC)) { Write-Host "No Defender."; pause; return }
    & $MPC -SignatureUpdate
    "[AV] updated" | Add-Content $LOG
    pause
}
function Threats {
    if (-not (Test-Path $MPC)) { Write-Host "No Defender."; pause; return }
    Get-MpThreat | Format-Table -AutoSize
    Get-MpThreatDetection | Format-Table -AutoSize
    pause
}
function Quar {
    $fp = Read-Host "File to remove"
    if (-not (Test-Path $fp)) { Write-Host "Not found."; pause; return }
    Remove-Item $fp -Force
    "removed $fp" | Add-Content $LOG
    pause
}
function Offline {
    if (Test-Path $MPC) { & $MPC -BootSectorScan 2>$null }
    Start-MpWDOScan 2>$null
    "Offline scan requested." | Add-Content $LOG
    pause
}

while ($true) { Menu }