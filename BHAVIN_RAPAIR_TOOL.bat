@echo off
setlocal EnableDelayedExpansion
title BHAVIN REPAIR + ANTIVIRUS TOOL
color 0B
net session >nul 2>&1
if errorlevel 1 (echo Run as Administrator. & pause & exit /b 1)
for /f "tokens=2 delims==" %%a in ('wmic os get localdatetime /value') do set LDT=%%a
set TS=%LDT:~0,8%_%LDT:~8,6%
set BK=%~dp0RepairBackup_%TS%
set LOG=%~dp0RepairLog_%TS%.txt
mkdir "%BK%" >nul 2>&1
echo Repair log started %TS% > "%LOG%"
set "MPC=%ProgramFiles%\Windows Defender\MpCmdRun.exe"
if not exist "%MPC%" set "MPC=%ProgramFiles(x86)%\Windows Defender\MpCmdRun.exe"
:MENU
echo ================================================================
echo   BHAVIN REPAIR + ANTIVIRUS TOOL
echo   Backups: %BK%
echo ================================================================
echo   REPAIR: 1 USB fix  2 autorun  3 policies  4 assoc  5 explorer
echo           6 hosts  7 startup  8 sfc  9 net  A all
echo   AV:     B quick  C full  D custom  E update  F threats
echo           G remove file  H offline scan
echo   0 exit
set /p CH=Choose:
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
if /i "%CH%"=="B" goto QSCAN
if /i "%CH%"=="C" goto FSCAN
if /i "%CH%"=="D" goto CSCAN
if /i "%CH%"=="E" goto UPD
if /i "%CH%"=="F" goto THREATS
if /i "%CH%"=="G" goto QUAR
if /i "%CH%"=="H" goto OFFLINE
if /i "%CH%"=="0" goto END
goto MENU
:USBFIX
echo WARNING: removable drives only, never C:
set /p DRV=Drive letter (e.g. E):
set DRV=%DRV:~0,1%
if /i "%DRV%:"=="%SystemDrive%" (echo Refusing system drive. & pause & goto MENU)
if not exist "%DRV%:\" (echo Not found. & pause & goto MENU)
attrib -s -h -r "%DRV%:\*" /s /d >nul 2>&1
echo [USB] attrs cleared >> "%LOG%"
if exist "%DRV%:\autorun.inf" (attrib -s -h -r "%DRV%:\autorun.inf" >nul & move /y "%DRV%:\autorun.inf" "%BK%\autorun_%DRV%.inf.bak" >nul & echo autorun removed)
echo Root .lnk files:
dir /b "%DRV%:\*.lnk" 2>nul
set /p DL=Delete root .lnk? [Y/N]:
if /i "!DL!"=="Y" (del /f /q "%DRV%:\*.lnk" >nul 2>&1 & echo deleted)
echo Root executables:
dir /b "%DRV%:\*.exe" "%DRV%:\*.scr" "%DRV%:\*.vbs" "%DRV%:\*.js" "%DRV%:\*.bat" 2>nul
pause & goto MENU
:AUTORUN
for %%D in (C D E F G H I J K L M N O P Q R S T U V W X Y Z) do if exist "%%D:\autorun.inf" (attrib -s -h -r "%%D:\autorun.inf" >nul & move /y "%%D:\autorun.inf" "%BK%\autorun_%%D.inf.bak" >nul & echo removed %%D:\autorun.inf)
reg add "HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\Explorer" /v NoDriveTypeAutoRun /t REG_DWORD /d 255 /f >nul
echo [AUTORUN] done >> "%LOG%"
pause & goto MENU
:POLICIES
call :DO_POLICIES
pause & goto MENU
:DO_POLICIES
for %%R in (HKCU HKLM) do for %%V in (DisableTaskMgr DisableRegistryTools DisableCMD) do reg delete "%%R\Software\Microsoft\Windows\CurrentVersion\Policies\System" /v %%V /f >nul 2>&1
for %%R in (HKCU HKLM) do for %%V in (NoFolderOptions NoRun NoControlPanel NoViewContextMenu) do reg delete "%%R\Software\Microsoft\Windows\CurrentVersion\Policies\Explorer" /v %%V /f >nul 2>&1
reg delete "HKCU\Software\Policies\Microsoft\Windows\System" /v DisableCMD /f >nul 2>&1
reg delete "HKLM\SOFTWARE\Policies\Microsoft\Windows\System" /v DisableCMD /f >nul 2>&1
echo Policies restored. >> "%LOG%"
exit /b
:ASSOC
reg add "HKLM\SOFTWARE\Classes\.exe" /ve /t REG_SZ /d "exefile" /f >nul
reg add "HKLM\SOFTWARE\Classes\exefile\shell\open\command" /ve /t REG_SZ /d "\"%%1\" %%*" /f >nul
reg add "HKLM\SOFTWARE\Classes\.lnk" /ve /t REG_SZ /d "lnkfile" /f >nul
reg add "HKLM\SOFTWARE\Classes\.bat" /ve /t REG_SZ /d "batfile" /f >nul
reg add "HKLM\SOFTWARE\Classes\batfile\shell\open\command" /ve /t REG_SZ /d "\"%%1\" %%*" /f >nul
reg add "HKLM\SOFTWARE\Classes\.cmd" /ve /t REG_SZ /d "cmdfile" /f >nul
reg add "HKLM\SOFTWARE\Classes\cmdfile\shell\open\command" /ve /t REG_SZ /d "\"%%1\" %%*" /f >nul
reg add "HKLM\SOFTWARE\Classes\.com" /ve /t REG_SZ /d "comfile" /f >nul
reg add "HKLM\SOFTWARE\Classes\comfile\shell\open\command" /ve /t REG_SZ /d "\"%%1\" %%*" /f >nul
for %%E in (.exe .lnk .bat .cmd .com) do reg delete "HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\FileExts\%%E\UserChoice" /f >nul 2>&1
echo Associations restored. >> "%LOG%"
pause & goto MENU
:EXPLORER
set ADV=HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced
reg add "%ADV%" /v Hidden /t REG_DWORD /d 1 /f >nul
reg add "%ADV%" /v HideFileExt /t REG_DWORD /d 0 /f >nul
reg add "%ADV%" /v ShowSuperHidden /t REG_DWORD /d 1 /f >nul
echo Explorer updated. >> "%LOG%"
pause & goto MENU
:HOSTS
set HF=%SystemRoot%\System32\drivers\etc\hosts
attrib -r -s -h "%HF%" >nul 2>&1
copy /y "%HF%" "%BK%\hosts.bak" >nul
> "%HF%" echo # Copyright (c) 1993-2009 Microsoft Corp.
>> "%HF%" echo 127.0.0.1 localhost
echo hosts reset. >> "%LOG%"
pause & goto MENU
:STARTUP
reg query "HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Run" 2>nul
reg query "HKCU\Software\Microsoft\Windows\CurrentVersion\Run" 2>nul
reg query "HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Winlogon" /v Shell 2>nul
reg query "HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Winlogon" /v Userinit 2>nul
set /p WY=Reset Winlogon? [Y/N]:
if /i "%WY%"=="Y" (reg add "HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Winlogon" /v Shell /t REG_SZ /d "explorer.exe" /f >nul & reg add "HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Winlogon" /v Userinit /t REG_SZ /d "%SystemRoot%\system32\userinit.exe," /f >nul & echo Winlogon reset.)
pause & goto MENU
:SFC
sfc /scannow
echo [SFC] done >> "%LOG%"
pause & goto MENU
:NET
netsh winsock reset
netsh int ip reset
ipconfig /flushdns
echo [NET] done >> "%LOG%"
pause & goto MENU
:ALL
call :POLICIES
call :ASSOC
call :EXPLORER
echo All repairs done. Restart PC.
pause & goto MENU
:QSCAN
if not exist "%MPC%" (echo No Defender. & pause & goto MENU)
"%MPC%" -Scan -ScanType 1
echo [AV] quick done >> "%LOG%"
pause & goto MENU
:FSCAN
if not exist "%MPC%" (echo No Defender. & pause & goto MENU)
"%MPC%" -Scan -ScanType 2
echo [AV] full done >> "%LOG%"
pause & goto MENU
:CSCAN
if not exist "%MPC%" (echo No Defender. & pause & goto MENU)
set /p TGT=Path to scan:
if not exist "%TGT%" (echo Not found. & pause & goto MENU)
"%MPC%" -Scan -ScanType 3 -File "%TGT%"
echo [AV] custom %TGT% done >> "%LOG%"
pause & goto MENU
:UPD
if not exist "%MPC%" (echo No Defender. & pause & goto MENU)
"%MPC%" -SignatureUpdate
echo [AV] updated >> "%LOG%"
pause & goto MENU
:THREATS
if not exist "%MPC%" (echo No Defender. & pause & goto MENU)
powershell -NoProfile -Command "Get-MpThreat | Format-Table -AutoSize" 2>nul
powershell -NoProfile -Command "Get-MpThreatDetection | Format-Table -AutoSize" 2>nul
pause & goto MENU
:QUAR
set /p FP=File to remove:
if not exist "%FP%" (echo Not found. & pause & goto MENU)
del /f /q "%FP%" >nul 2>&1
echo removed %FP% >> "%LOG%"
pause & goto MENU
:OFFLINE
if exist "%MPC%" "%MPC%" -BootSectorScan 2>nul
powershell -NoProfile -Command "Start-MpWDOScan" 2>nul
echo Offline scan requested. >> "%LOG%"
pause & goto MENU
:END
echo Log: %LOG%
endlocal
exit /b 0
