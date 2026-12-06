@echo off
setlocal EnableDelayedExpansion
title Offline Infection Repair Tool - Windows 7
color 0B

:: ---------- Admin check ----------
net session >nul 2>&1
if errorlevel 1 (
    echo This tool must be run as Administrator.
    echo Right-click the file and choose "Run as administrator".
    pause
    exit /b 1
)

:: ---------- Timestamp, backup folder, log ----------
for /f "tokens=2 delims==" %%a in ('wmic os get localdatetime /value') do set LDT=%%a
set TS=%LDT:~0,8%_%LDT:~8,6%
set BK=%~dp0RepairBackup_%TS%
set LOG=%~dp0RepairLog_%TS%.txt
mkdir "%BK%" >nul 2>&1
echo Repair log started %TS% > "%LOG%"

:MENU
cls
echo ================================================================
echo   OFFLINE INFECTION REPAIR TOOL  -  Windows 7
echo   Backups: %BK%
echo ================================================================
echo.
echo   1. Fix a USB/external drive  [unhide files, remove autorun, shortcut virus]
echo   2. Remove autorun.inf from all drives
echo   3. Re-enable Task Manager / Regedit / CMD / Folder Options
echo   4. Repair file associations  [.exe .lnk .bat .cmd .com]
echo   5. Show hidden files and file extensions in Explorer
echo   6. Reset hosts file to Windows default
echo   7. Check startup entries  [view only] and repair Winlogon Shell/Userinit
echo   8. Run System File Checker  [sfc /scannow, offline, takes a while]
echo   9. Reset Winsock and TCP/IP  [fixes malware network breakage]
echo   A. Run ALL safe registry repairs  [3, 4, 5, 7-Winlogon]
echo   0. Exit
echo.
set /p CH=Choose an option: 
if /i "%CH%"=="1" goto USBFIX
if /i "%CH%"=="2" goto AUTORUN
if /i "%CH%"=="3" goto POLICIES
if /i "%CH%"=="4" goto ASSOC
if /i "%CH%"=="5" goto EXPLORER
if /i "%CH%"=="6" goto HOSTS
if /i "%CH%"=="7" goto STARTUP
if /i "%CH%"=="8" goto SFC
if /i "%CH%"=="9" goto NET
if /i "%CH%"=="A" goto ALL
if /i "%CH%"=="0" goto END
goto MENU

:: ================================================================
:USBFIX
echo.
echo WARNING: use this only on removable drives, never on C:
set /p DRV=Enter the drive letter to repair, for example E: 
set DRV=%DRV:~0,1%
if /i "%DRV%:"=="%SystemDrive%" (
    echo Refusing to run on the system drive.
    pause & goto MENU
)
if not exist "%DRV%:\" (
    echo Drive %DRV%: not found.
    pause & goto MENU
)
echo Clearing hidden/system/read-only flags on %DRV%: ...
attrib -s -h -r "%DRV%:\*" /s /d >nul 2>&1
echo [USB] attributes cleared on %DRV%: >> "%LOG%"
if exist "%DRV%:\autorun.inf" (
    attrib -s -h -r "%DRV%:\autorun.inf" >nul 2>&1
    move /y "%DRV%:\autorun.inf" "%BK%\autorun_%DRV%.inf.bak" >nul
    echo Removed autorun.inf, copy saved in backup folder.
    echo [USB] autorun.inf quarantined >> "%LOG%"
)
echo.
echo Shortcut files in the root of %DRV%: 
dir /b "%DRV%:\*.lnk" 2>nul
if errorlevel 1 (
    echo   none found.
) else (
    echo.
    echo Shortcut-virus drives replace your folders with .lnk files; your real
    echo folders are now visible again. Deleting the fake shortcuts is usually safe.
    set /p DL=Delete these root .lnk files? [Y/N]: 
    if /i "!DL!"=="Y" (
        del /f /q "%DRV%:\*.lnk" >nul 2>&1
        echo [USB] root .lnk files deleted on %DRV%: >> "%LOG%"
        echo Deleted.
    )
)
echo.
echo Executables in the root of %DRV%: [check for ones named like your folders]
dir /b "%DRV%:\*.exe" "%DRV%:\*.scr" "%DRV%:\*.vbs" "%DRV%:\*.js" "%DRV%:\*.bat" 2>nul
echo.
echo If any file above is not yours, delete it manually, then scan the drive
echo with an offline antivirus.
pause & goto MENU

:: ================================================================
:AUTORUN
echo.
for %%D in (C D E F G H I J K L M N O P Q R S T U V W X Y Z) do (
    if exist "%%D:\autorun.inf" (
        attrib -s -h -r "%%D:\autorun.inf" >nul 2>&1
        move /y "%%D:\autorun.inf" "%BK%\autorun_%%D.inf.bak" >nul 2>&1
        echo Removed %%D:\autorun.inf
        echo [AUTORUN] removed %%D:\autorun.inf >> "%LOG%"
    )
)
echo Done. Also disabling AutoRun for all drive types...
reg add "HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\Explorer" /v NoDriveTypeAutoRun /t REG_DWORD /d 255 /f >nul
echo [AUTORUN] NoDriveTypeAutoRun=255 >> "%LOG%"
pause & goto MENU

:: ================================================================
:POLICIES
call :DO_POLICIES
pause & goto MENU

:DO_POLICIES
reg export "HKCU\Software\Microsoft\Windows\CurrentVersion\Policies" "%BK%\HKCU_Policies.reg" /y >nul 2>&1
reg export "HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies" "%BK%\HKLM_Policies.reg" /y >nul 2>&1
reg export "HKCU\Software\Policies" "%BK%\HKCU_SoftwarePolicies.reg" /y >nul 2>&1
for %%R in (HKCU HKLM) do (
    reg delete "%%R\Software\Microsoft\Windows\CurrentVersion\Policies\System" /v DisableTaskMgr /f >nul 2>&1
    reg delete "%%R\Software\Microsoft\Windows\CurrentVersion\Policies\System" /v DisableRegistryTools /f >nul 2>&1
    reg delete "%%R\Software\Microsoft\Windows\CurrentVersion\Policies\System" /v DisableCMD /f >nul 2>&1
    reg delete "%%R\Software\Microsoft\Windows\CurrentVersion\Policies\Explorer" /v NoFolderOptions /f >nul 2>&1
    reg delete "%%R\Software\Microsoft\Windows\CurrentVersion\Policies\Explorer" /v NoRun /f >nul 2>&1
    reg delete "%%R\Software\Microsoft\Windows\CurrentVersion\Policies\Explorer" /v NoControlPanel /f >nul 2>&1
    reg delete "%%R\Software\Microsoft\Windows\CurrentVersion\Policies\Explorer" /v NoViewContextMenu /f >nul 2>&1
)
reg delete "HKCU\Software\Policies\Microsoft\Windows\System" /v DisableCMD /f >nul 2>&1
reg delete "HKLM\SOFTWARE\Policies\Microsoft\Windows\System" /v DisableCMD /f >nul 2>&1
echo Policies restored: Task Manager, Registry Editor, CMD, Folder Options, Run, Control Panel.
echo [POLICIES] restrictions removed >> "%LOG%"
exit /b

:: ================================================================
:ASSOC
call :DO_ASSOC
pause & goto MENU

:DO_ASSOC
reg export "HKCR\.exe" "%BK%\HKCR_exe.reg" /y >nul 2>&1
reg export "HKCR\exefile" "%BK%\HKCR_exefile.reg" /y >nul 2>&1
reg export "HKCR\.lnk" "%BK%\HKCR_lnk.reg" /y >nul 2>&1
reg export "HKCR\lnkfile" "%BK%\HKCR_lnkfile.reg" /y >nul 2>&1
reg add "HKLM\SOFTWARE\Classes\.exe" /ve /t REG_SZ /d "exefile" /f >nul
reg add "HKLM\SOFTWARE\Classes\exefile" /ve /t REG_SZ /d "Application" /f >nul
reg add "HKLM\SOFTWARE\Classes\exefile\shell\open\command" /ve /t REG_SZ /d "\"%%1\" %%*" /f >nul
reg add "HKLM\SOFTWARE\Classes\.lnk" /ve /t REG_SZ /d "lnkfile" /f >nul
reg add "HKLM\SOFTWARE\Classes\.bat" /ve /t REG_SZ /d "batfile" /f >nul
reg add "HKLM\SOFTWARE\Classes\batfile\shell\open\command" /ve /t REG_SZ /d "\"%%1\" %%*" /f >nul
reg add "HKLM\SOFTWARE\Classes\.cmd" /ve /t REG_SZ /d "cmdfile" /f >nul
reg add "HKLM\SOFTWARE\Classes\cmdfile\shell\open\command" /ve /t REG_SZ /d "\"%%1\" %%*" /f >nul
reg add "HKLM\SOFTWARE\Classes\.com" /ve /t REG_SZ /d "comfile" /f >nul
reg add "HKLM\SOFTWARE\Classes\comfile\shell\open\command" /ve /t REG_SZ /d "\"%%1\" %%*" /f >nul
:: Remove per-user overrides that malware uses to hijack these types
for %%E in (.exe .lnk .bat .cmd .com) do (
    reg delete "HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\FileExts\%%E\UserChoice" /f >nul 2>&1
)
echo File associations restored for .exe .lnk .bat .cmd .com
echo [ASSOC] restored >> "%LOG%"
exit /b

:: ================================================================
:EXPLORER
call :DO_EXPLORER
pause & goto MENU

:DO_EXPLORER
set ADV=HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced
reg export "%ADV%" "%BK%\Explorer_Advanced.reg" /y >nul 2>&1
reg add "%ADV%" /v Hidden /t REG_DWORD /d 1 /f >nul
reg add "%ADV%" /v HideFileExt /t REG_DWORD /d 0 /f >nul
reg add "%ADV%" /v ShowSuperHidden /t REG_DWORD /d 1 /f >nul
echo Explorer will now show hidden files, protected OS files and extensions.
echo Restart Explorer or log off/on for the change to apply.
echo [EXPLORER] hidden files and extensions shown >> "%LOG%"
exit /b

:: ================================================================
:HOSTS
set HF=%SystemRoot%\System32\drivers\etc\hosts
echo.
echo Current hosts file entries that are not comments:
findstr /v /b /c:"#" "%HF%" | findstr /r /v "^$"
echo.
set /p HY=Reset hosts file to the Windows 7 default? [Y/N]: 
if /i not "%HY%"=="Y" goto MENU
attrib -r -s -h "%HF%" >nul 2>&1
copy /y "%HF%" "%BK%\hosts.bak" >nul
> "%HF%" echo # Copyright (c) 1993-2009 Microsoft Corp.
>> "%HF%" echo #
>> "%HF%" echo # This is a sample HOSTS file used by Microsoft TCP/IP for Windows.
>> "%HF%" echo #
>> "%HF%" echo # localhost name resolution is handled within DNS itself.
>> "%HF%" echo #	127.0.0.1       localhost
>> "%HF%" echo #	::1             localhost
echo hosts file reset, old copy saved in backup folder.
echo [HOSTS] reset to default >> "%LOG%"
pause & goto MENU

:: ================================================================
:STARTUP
echo.
echo ---- HKLM Run ----
reg query "HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Run" 2>nul
echo ---- HKCU Run ----
reg query "HKCU\Software\Microsoft\Windows\CurrentVersion\Run" 2>nul
echo ---- HKLM RunOnce ----
reg query "HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\RunOnce" 2>nul
echo ---- HKCU RunOnce ----
reg query "HKCU\Software\Microsoft\Windows\CurrentVersion\RunOnce" 2>nul
echo ---- Winlogon Shell / Userinit ----
reg query "HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Winlogon" /v Shell 2>nul
reg query "HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Winlogon" /v Userinit 2>nul
echo ---- Startup folders ----
dir /b "%ProgramData%\Microsoft\Windows\Start Menu\Programs\Startup" 2>nul
dir /b "%AppData%\Microsoft\Windows\Start Menu\Programs\Startup" 2>nul
echo.
echo Anything in the Run lists that you do not recognise is suspicious.
echo Remove one with:  reg delete "KEY" /v NAME /f
echo.
set /p WY=Reset Winlogon Shell and Userinit to Windows defaults? [Y/N]: 
if /i "%WY%"=="Y" call :DO_WINLOGON
pause & goto MENU

:DO_WINLOGON
reg export "HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Winlogon" "%BK%\Winlogon.reg" /y >nul 2>&1
reg add "HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Winlogon" /v Shell /t REG_SZ /d "explorer.exe" /f >nul
reg add "HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Winlogon" /v Userinit /t REG_SZ /d "%SystemRoot%\system32\userinit.exe," /f >nul
echo Winlogon Shell and Userinit reset.
echo [WINLOGON] reset >> "%LOG%"
exit /b

:: ================================================================
:SFC
echo.
echo Running System File Checker. This can take 15-30 minutes.
echo It repairs from the local component store, so no internet is needed.
echo If it asks for the Windows 7 disc, insert it.
sfc /scannow
echo [SFC] scan completed, see %SystemRoot%\Logs\CBS\CBS.log >> "%LOG%"
echo.
echo If SFC reports files it could not repair, run it again after a restart,
echo or repair from the Windows 7 installation disc.
pause & goto MENU

:: ================================================================
:NET
echo.
netsh winsock reset
netsh int ip reset
ipconfig /flushdns
echo [NET] winsock and tcp/ip reset >> "%LOG%"
echo Restart the PC to finish.
pause & goto MENU

:: ================================================================
:ALL
call :DO_POLICIES
call :DO_ASSOC
call :DO_EXPLORER
call :DO_WINLOGON
echo.
echo All registry repairs done. Restart the PC.
pause & goto MENU

:END
echo Log saved to %LOG%
endlocal
exit /b 0
