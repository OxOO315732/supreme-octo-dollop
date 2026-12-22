@echo off
setlocal enabledelayedexpansion

:: 0x00315732
:: serzhan

:: -----------------------------------------------------------------------------------------------------------------------------------
:: ANSII
chcp 1251 > nul

appwiz.cpl

:: First if inventory.csv is open/locked
set "file=inventory.csv"
:: if file not exist it jumps to proceed
if not exist "!file" (
    goto proceed
)

2>nul (
    rename "!file!" "!file!" 
) && (
    echo File is NOT open - safe to proceed
) || (
    echo File is OPEN or locked - close it first
    pause
    exit /b 1
)
:proceed
:: -----------------------------------------------------------------------------------------------------------------------------------



:: -----------------------------------------------------------------------------------------------------------------------------------
:: Retrieve Basic System Info
set "blacklistFile=blacklist.txt"
set "whitelistFile=whitelist.txt"
:: -----------------------------------------------------------------------------------------------------------------------------------



:: -----------------------------------------------------------------------------------------------------------------------------------
if exist "org.txt" (
    set /p org=<"org.txt"
    goto :collect
)

cls
echo ===================================================
echo Select an organization (%targetCity%):
echo ===================================================
echo 1. Org 1
echo 2. Org 2
echo 3. Org 3
echo ===================================================

:: Display text and wait for keys 1, 2, or 3 to be pressed
echo Enter the organization number (1-3):
choice /C 123 /N /M "Your choice: "

:: Logic: Errorlevels must be checked in descending order (highest to lowest)
:: Each line sets the organization name and jumps to the data collection label
if errorlevel 3 set "org=Org1" & goto :collect
if errorlevel 2 set "org=Org2" & goto :collect
if errorlevel 1 set "org=Org3" & goto :collect

:collect
echo Wait...
:: -----------------------------------------------------------------------------------------------------------------------------------



:: -----------------------------------------------------------------------------------------------------------------------------------
:: Retrieve Basic System Info
set "pc=%COMPUTERNAME%"
:: -----------------------------------------------------------------------------------------------------------------------------------



:: -----------------------------------------------------------------------------------------------------------------------------------
:: Retrieve Usernames
:: We use 'tokens=1,2,3,*'
:: %%A = Date, %%B = Time, %%C = <DIR>, %%D = Folder Name
for /f "tokens=1,2,3,*" %%A in ('dir "C:\Users" /ad /tw /o:d /-c') do (
    set "D=%%A"
    set "TYPE=%%C"
    set "NAME=%%D"

    :: We only care about lines where the 3rd column is <DIR>
    if /I "!TYPE!"=="<DIR>" (
        set "SKIP=0"

        :: Filter out system/default folders
        for %%S in ("." ".." "All Users" "Default" "Default User" "Public" "WDAGUtilityAccount" "defaultuser0" "     " "                ") do (
            if /I "!NAME!"=="%%~S" set "SKIP=1"
        )

        :: Output the Date and Name together
        if "!SKIP!"=="0" (
            if "!users!"=="" (
                set "users=!NAME! - !D!" 
            ) else (
                set "users=!users!, !NAME! - !D!"
            )
        )
    )
)
:: -----------------------------------------------------------------------------------------------------------------------------------



:: -----------------------------------------------------------------------------------------------------------------------------------
:: Check for Administrative Rights
whoami /groups | findstr /c:"S-1-5-32-544" >nul
if %errorLevel% == 0 (set "adm=Admin") else (set "adm=User")
:: -----------------------------------------------------------------------------------------------------------------------------------



:: -----------------------------------------------------------------------------------------------------------------------------------
:: Retrieve Domain/Workgroup info using PowerShell WMI queries
:: Get the build number from the registry
for /f "tokens=3" %%a in ('reg query "HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion" /v CurrentBuild') do set "build=%%a"

:: Windows 11 build numbers are 22000 or higher
if %build% GEQ 22000 (
    for /f "usebackq tokens=*" %%a in (`powershell -command "(Get-WmiObject Win32_ComputerSystem).Domain"`) do set "raw_name=%%a"
    for /f "usebackq tokens=*" %%b in (`powershell -command "(Get-WmiObject Win32_ComputerSystem).PartOfDomain"`) do set "is_dom=%%b"
) else (
    for /f "tokens=2 delims==" %%a in ('wmic computersystem get domain /value') do set "raw_name=%%a" 
    for /f "tokens=2 delims==" %%b in ('wmic computersystem get partofdomain /value') do set "is_dom=%%b"
)
:: -----------------------------------------------------------------------------------------------------------------------------------



:: -----------------------------------------------------------------------------------------------------------------------------------
:: Format the Domain string based on membership status
if /i "%is_dom%" == "True" (set "dom=Domain: %raw_name%") else (set "dom=Workgroup: %raw_name%")
:: -----------------------------------------------------------------------------------------------------------------------------------



:: -----------------------------------------------------------------------------------------------------------------------------------
:: Antivirus
:: 1. Initialize the variable
set "kav=No"

:: Kaspersky Security Center Bases Update & Retranslation
tasklist /FI "IMAGENAME eq Up2Date.exe" 2>nul | find /I "Up2Date.exe" >nul
if %errorLevel% == 0 (
    if "!kav!"=="No" (set "kav=Kaspersky Bases Update") else (set "kav=!kav!, Kaspersky Bases Update")
)

:: Kaspersky Endpoint Security for Windows
tasklist /FI "IMAGENAME eq avp.exe" 2>nul | find /I "avp.exe" >nul
if %errorLevel% == 0 (
    if "!kav!"=="No" (set "kav=KES for Windows") else (set "kav=!kav!, KES for Windows")
)

:: Kaspersky Security Center Vulnerability Assessment
tasklist /FI "IMAGENAME eq vapm.exe" 2>nul | find /I "vapm.exe" >nul
if %errorLevel% == 0 (
    if "!kav!"=="No" (set "kav=KSC Vulnerability Assessment") else (set "kav=!kav!, KSC Vulnerability Assessment")
)

:: Kaspersky Network Agent
tasklist /FI "IMAGENAME eq klnagent.exe" 2>nul | find /I "klnagent.exe" >nul
if %errorLevel% == 0 (
    if "!kav!"=="No" (set "kav=KSC Network Agent") else (set "kav=!kav!, KSC Network Agent")
)

:: Kaspersky GUI
tasklist /FI "IMAGENAME eq avpui.exe" 2>nul | find /I "avpui.exe" >nul
if %errorLevel% == 0 (
    if "!kav!"=="No" (set "kav=KES GUI") else (set "kav=!kav!, KES GUI")
)

:: Kaspersky Seamless Update Service
tasklist /FI "IMAGENAME eq avpsus.exe" 2>nul | find /I "avpsus.exe" >nul
if %errorLevel% == 0 (
    if "!kav!"=="No" (set "kav=Seamless Update Service") else (set "kav=!kav!, Seamless Update Service")
)
:: -----------------------------------------------------------------------------------------------------------------------------------



:: -----------------------------------------------------------------------------------------------------------------------------------
:: DLP - Info watch tool
:: 1. Initialize the variable
set "iw=No"

:: Info Watch Deploy Agent
tasklist /FI "IMAGENAME eq IWDeployAgent.exe" 2>nul | find /I "IWDeployAgent.exe" >nul
if !errorLevel! == 0 (
    if "!iw!" == "No" (set "iw=Info Watch Deploy Agent") else (set "iw=!iw!, Info Watch Deploy Agent")
)

:: Info Watch Monitor Transparent Proxy
tasklist /FI "IMAGENAME eq IWProxy.exe" 2>nul | find /I "IWProxy.exe" >nul
if !errorLevel! == 0 (
    if "!iw!" == "No" (set "iw=Info Watch Monitor Transparent Proxy") else (set "iw=!iw!, Info Watch Monitor Transparent Proxy")
)

:: Info Watch Device Monitor Remote Diagnostic
tasklist /FI "IMAGENAME eq iwrdiag.exe" 2>nul | find /I "iwrdiag.exe" >nul
if !errorLevel! == 0 (
    if "!iw!" == "No" (set "iw=Info Watch Device Monitor Remote Diagnostic") else (set "iw=!iw!, Info Watch Device Monitor Remote Diagnostic")
)

:: Info Watch Device Monitor ShadowCopy Service
tasklist /FI "IMAGENAME eq iwshcs.exe" 2>nul | find /I "iwshcs.exe" >nul
if !errorLevel! == 0 (
    if "!iw!" == "No" (set "iw=Info Watch Device Monitor ShadowCopy Service") else (set "iw=!iw!, Info Watch Device Monitor ShadowCopy Service")
)

:: Info Watch Device Monitor client service
tasklist /FI "IMAGENAME eq iwdmc.exe" 2>nul | find /I "iwdmc.exe" >nul
if !errorLevel! == 0 (
    if "!iw!" == "No" (set "iw=Info Watch Device Monitor client service") else (set "iw=!iw!, Info Watch Device Monitor client service")
)
:: -----------------------------------------------------------------------------------------------------------------------------------



:: -----------------------------------------------------------------------------------------------------------------------------------
:: List of registry paths to check
::set "listofsoftware1="
::set "regPaths=HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall"
::
::for %%R in (%regPaths%) do (
::    for /f "tokens=2*" %%A in ('reg query "%%~R" /s /v "DisplayName" 2^>nul ^| findstr "DisplayName"') do (
::        set "name=%%B"
::
::        if not "!name!"=="" (
::            set "name=!name:"=!"
::            set "name=!name:;= !"
::            set "skip="
::
::            :: Check each whitelist keyword  if name CONTAINS the keyword, skip it
::            if exist "%whitelistFile%" (
::                for /f "usebackq delims=" %%W in ("%whitelistFile%") do (
::                    echo !name! | findstr /i /l "%%W" >nul 2>&1 && set "skip=1"
::                )
::            )
::
::            if not defined skip (
::                if "!listofsoftware1!"=="" (
::                    set "listofsoftware1=!name!"
::                ) else (
::                    set "listofsoftware1=!listofsoftware1!, !name!"
::                )
::            )
::        )
::    )
::)
:: -----------------------------------------------------------------------------------------------------------------------------------



:: -----------------------------------------------------------------------------------------------------------------------------------
:: List of registry paths to check
::set "listofsoftware2="
::set "regPaths=HKLM\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall"
::
::for %%R in (%regPaths%) do (
::    for /f "tokens=2*" %%A in ('reg query "%%~R" /s /v "DisplayName" 2^>nul ^| findstr "DisplayName"') do (
::        set "name=%%B"
::
::        if not "!name!"=="" (
::            set "name=!name:"=!"
::            set "name=!name:;= !"
::            set "skip="
::
::            :: Check each whitelist keyword  if name CONTAINS the keyword, skip it
::            if exist "%whitelistFile%" (
::                for /f "usebackq delims=" %%W in ("%whitelistFile%") do (
::                    echo !name! | findstr /i /l "%%W" >nul 2>&1 && set "skip=1"
::                )
::            )
::
::            if not defined skip (
::                if "!listofsoftware2!"=="" (
::                    set "listofsoftware2=!name!"
::                ) else (
::                    set "listofsoftware2=!listofsoftware2!, !name!"
::                )
::            )
::        )
::    )
::)
:: -----------------------------------------------------------------------------------------------------------------------------------



:: -----------------------------------------------------------------------------------------------------------------------------------
:::: List of registry paths to check
::set "listofsoftware3="
::set "regPaths=HKCU\Software\Microsoft\Windows\CurrentVersion\Uninstall"
::
::for %%R in (%regPaths%) do (
::    for /f "tokens=2*" %%A in ('reg query "%%~R" /s /v "DisplayName" 2^>nul ^| findstr "DisplayName"') do (
::        set "name=%%B"
::
::        if not "!name!"=="" (
::            set "name=!name:"=!"
::            set "name=!name:;= !"
::            set "skip="
::
::            :: Check each whitelist keyword  if name CONTAINS the keyword, skip it
::            if exist "%whitelistFile%" (
::                for /f "usebackq delims=" %%W in ("%whitelistFile%") do (
::                    echo !name! | findstr /i /l "%%W" >nul 2>&1 && set "skip=1"
::                )
::            )
::
::            if not defined skip (
::                if "!listofsoftware3!"=="" (
::                    set "listofsoftware3=!name!"
::                ) else (
::                    set "listofsoftware3=!listofsoftware3!, !name!"
::                )
::            )
::        )
::    )
::)
:::: -----------------------------------------------------------------------------------------------------------------------------------



:: -----------------------------------------------------------------------------------------------------------------------------------
:: List of registry paths to check
::set "blacklistofsoftware1="
::set "regPaths=HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall"
::
::for %%R in (%regPaths%) do (
::    for /f "tokens=2*" %%A in ('reg query "%%~R" /s /v "DisplayName" 2^>nul ^| findstr "DisplayName"') do (
::        set "name=%%B"
::
::        if not "!name!"=="" (
::            set "name=!name:"=!"
::            set "name=!name:;= !"
::            set "match="
::
::            :: Check each blacklist keyword  if name CONTAINS the keyword, flag it
::            if exist "%blacklistFile%" (
::                for /f "usebackq delims=" %%B in ("%blacklistFile%") do (
::                    echo !name! | findstr /i /l "%%B" >nul 2>&1 && set "match=1"
::                )
::            )
::
::            :: Only append if it matched a blacklist keyword
::            if defined match (
::                if "!blacklistofsoftware1!"=="" (
::                    set "blacklistofsoftware1=!name!"
::                ) else (
::                    set "blacklistofsoftware1=!blacklistofsoftware1!, !name!"
::                )
::            )
::        )
::    )
::)
:: -----------------------------------------------------------------------------------------------------------------------------------



:: -----------------------------------------------------------------------------------------------------------------------------------
:: List of registry paths to check
::set "blacklistofsoftware2="
::set "regPaths=HKLM\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall"
::
::for %%R in (%regPaths%) do (
::    for /f "tokens=2*" %%A in ('reg query "%%~R" /s /v "DisplayName" 2^>nul ^| findstr "DisplayName"') do (
::        set "name=%%B"
::
::        if not "!name!"=="" (
::            set "name=!name:"=!"
::            set "name=!name:;= !"
::            set "match="
::
::            :: Check each blacklist keyword  if name CONTAINS the keyword, flag it
::            if exist "%blacklistFile%" (
::                for /f "usebackq delims=" %%B in ("%blacklistFile%") do (
::                    echo !name! | findstr /i /l "%%B" >nul 2>&1 && set "match=1"
::                )
::            )
::
::            :: Only append if it matched a blacklist keyword
::            if defined match (
::                if "!blacklistofsoftware2!"=="" (
::                    set "blacklistofsoftware2=!name!"
::                ) else (
::                    set "blacklistofsoftware2=!blacklistofsoftware2!, !name!"
::                )
::            )
::        )
::    )
::)
:: -----------------------------------------------------------------------------------------------------------------------------------



:: -----------------------------------------------------------------------------------------------------------------------------------
:: List of registry paths to check
::set "blacklistofsoftware3="
::set "regPaths=HKCU\Software\Microsoft\Windows\CurrentVersion\Uninstall"
::
::for %%R in (%regPaths%) do (
::    for /f "tokens=2*" %%A in ('reg query "%%~R" /s /v "DisplayName" 2^>nul ^| findstr "DisplayName"') do (
::        set "name=%%B"
::
::        if not "!name!"=="" (
::            set "name=!name:"=!"
::            set "name=!name:;= !"
::            set "match="
::
::            :: Check each blacklist keyword  if name CONTAINS the keyword, flag it
::            if exist "%blacklistFile%" (
::                for /f "usebackq delims=" %%B in ("%blacklistFile%") do (
::                    echo !name! | findstr /i /l "%%B" >nul 2>&1 && set "match=1"
::                )
::            )
::
::            :: Only append if it matched a blacklist keyword
::            if defined match (
::                if "!blacklistofsoftware3!"=="" (
::                    set "blacklistofsoftware3=!name!"
::                ) else (
::                    set "blacklistofsoftware3=!blacklistofsoftware3!, !name!"
::                )
::            )
::        )
::    )
::)
:: -----------------------------------------------------------------------------------------------------------------------------------



:: -----------------------------------------------------------------------------------------------------------------------------------
:: User Notes
cls
set "notes="

:: Prompt the user. 
set /p notes="Please enter your notes: "

:: Use 'if not defined' for a cleaner, faster check.
:: Use !notes! instead of %notes% to handle special characters safely.
if not defined notes (
    set "notes= "
) else (
    :: 1. Remove double quotes to prevent syntax breaking
    set "notes=!notes:"=!"
    
    :: 2. Remove semicolons to sanitize the string
    set "notes=!notes:;=!"
)

echo "Wait..."
:: -----------------------------------------------------------------------------------------------------------------------------------



:: -----------------------------------------------------------------------------------------------------------------------------------
:: Initialize an empty variable to hold the combined results
::set "final_list="
::
:::: Check software 1
::if defined blacklistofsoftware1 (
::    set "final_list=!blacklistofsoftware1!"
::)
::
:::: Check software 2
::if defined blacklistofsoftware2 (
::    if defined final_list (
::        set "final_list=!final_list!, !blacklistofsoftware2!"
::    ) else (
::        set "final_list=!blacklistofsoftware2!"
::    )
::)
::
:::: Check software 3
::if defined blacklistofsoftware3 (
::    if defined final_list (
::        set "final_list=!final_list!, !blacklistofsoftware3!"
::    ) else (
::        set "final_list=!blacklistofsoftware3!"
::    )
::)
:: -----------------------------------------------------------------------------------------------------------------------------------



:: -----------------------------------------------------------------------------------------------------------------------------------
:: Automatically detect the folder where this script is located
set "BASE_DIR=%~dp0"
set "CSV_FILE=%BASE_DIR%inventory.csv"

:: 1. Initialize CSV with headers if it doesn't exist
if not exist "%CSV_FILE%" (
    echo ; ;;;Kaspersky;INFOWATCH; ; > "%CSV_FILE%"
)

:: 2. Handle empty variables and sanitize data
:: We replace quotes with double-quotes (CSV standard) and handle empty values
for %%A in (org pc users dom kav iw adm listofsoftware notes) do (
    if "!%%A!"=="" (
        set "clean_%%A=None"
    ) else (
        set "temp_val=!%%A!"
        :: Escape double quotes by doubling them to maintain CSV integrity
        set "clean_%%A=!temp_val:"=""!"
    )
)

:: 3. Get current timestamp (Standard Batch method)
set "tstamp=%date% %time%"

:: 4. Append data directly to the CSV file
:: Each variable is wrapped in double quotes to handle spaces or commas in the data
echo "!clean_org!";"!clean_pc!";"!clean_users!";"!clean_dom!";"!clean_kav!";"!clean_iw!";"!clean_adm!";"!notes!" >> "%CSV_FILE%"

if %ERRORLEVEL% EQU 0 (
    echo [SUCCESS] Data appended to %CSV_FILE%.
) else (
    echo [ERROR] Failed to write to CSV.
)
:: -----------------------------------------------------------------------------------------------------------------------------------



:: -----------------------------------------------------------------------------------------------------------------------------------
cls
type kitty.txt
echo Completed!
pause
:: -----------------------------------------------------------------------------------------------------------------------------------
