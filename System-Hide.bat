@echo off 2>nul
:: --- Stash command-line arguments (icon drop) while delayed expansion is
::     still OFF, so paths containing &, spaces and ! survive intact. The
::     quoted arguments are replayed from this file in DROP mode; lines read
::     by for /f under disabled delayed expansion are never corrupted. ---
set "SH_TEMPDIR=%TEMP%"
if not defined TEMP set "SH_TEMPDIR=%SystemRoot%\Temp"
rem Fresh random names that do not collide with a leftover file from an
rem earlier run, so a stale list can never be replayed as this run's.
:SH_TEMP_NAMES
set "SH_ARGFILE=%SH_TEMPDIR%\~sh_args_%RANDOM%%RANDOM%.tmp"
set "SH_LISTFILE=%SH_TEMPDIR%\~sh_list_%RANDOM%%RANDOM%.tmp"
if exist "%SH_ARGFILE%" goto SH_TEMP_NAMES
if exist "%SH_LISTFILE%" goto SH_TEMP_NAMES
if "%~1"=="" goto SH_STASH_DONE
set "SH_DROPPED=1"
:SH_STASH_LOOP
>>"%SH_ARGFILE%" echo "%~1"
if errorlevel 1 goto SH_TEMP_FAIL
if not exist "%SH_ARGFILE%" goto SH_TEMP_FAIL
shift
if not "%~1"=="" goto SH_STASH_LOOP
goto SH_STASH_DONE
:SH_TEMP_FAIL
echo [ERROR] Could not write the temporary file in "%SH_TEMPDIR%".
echo         Nothing was changed. Check that the folder is writable.
del "%SH_ARGFILE%" >nul 2>&1
pause
exit /b 1
:SH_STASH_DONE
for /f "tokens=2 delims=:" %%C in ('chcp') do set "OLD_CP=%%C"
if defined OLD_CP set "OLD_CP=%OLD_CP: =%"
chcp 65001 >nul
title System Hide
color 0A
mode con: cols=78 lines=32
setlocal EnableExtensions EnableDelayedExpansion
set "PUSHED=0"
pushd "%~dp0"
if errorlevel 1 (
    echo [ERROR] Could not switch to the script folder. Nothing was changed.
    pause
    del "%SH_ARGFILE%" >nul 2>&1
    del "%SH_LISTFILE%" >nul 2>&1
    color
    if defined OLD_CP chcp %OLD_CP% >nul
    exit /b 1
)
set "PUSHED=1"
set "SCRIPT=%~nx0"
set "SCRIPT_FULL=%~f0"
set "SCRIPT_DIR=%~dp0"
set "OK_COUNT=0"
set "FAIL_COUNT=0"
set "SKIP_COUNT=0"
set "PRV_IDX=0"
set "ALL_CNT=0"
set "IDX=0"
set "SEL_TOTAL=0"
set "LAST_FAIL=0"
set "EMPTY_IN=0"

:: ==========================================================================
::  SYSTEM HIDE - System + Hidden Attribute Manager
::  Hide   = attrib +s +h
::  Unhide = attrib -s -h
::  Safe: Never deletes, encrypts, or moves any file or folder.
:: ==========================================================================

if defined SH_DROPPED goto DROP_MODE

:: ==========================================================================
::  MAIN MENU
:: ==========================================================================
:MAIN_MENU
call :DRAW_HEADER "MAIN MENU"
echo.
echo   Choose an operation:
echo.
echo    [1] Hide   - Make files System + Hidden
echo    [2] Unhide - Restore System + Hidden files
echo.
echo   Note: Only attributes (+s +h / -s -h) are changed.
echo         Files are never deleted, encrypted, or moved.
echo.
call :DRAW_FOOTER "[B] Back (Exit)   [0] Exit"
set "CHOICE="
set /p "CHOICE=  Select > "
if not defined CHOICE set /a "EMPTY_IN+=1"
if not defined CHOICE if !EMPTY_IN! GEQ 100 goto EXIT_APP
if defined CHOICE set "EMPTY_IN=0"
if not defined CHOICE goto MAIN_INVALID
set "CMD_KEY=!CHOICE: =!"
if not defined CMD_KEY goto MAIN_INVALID
if /i "!CMD_KEY!"=="1" (
    call :SET_MODE "HIDE"
    goto SUBMENU
)
if /i "!CMD_KEY!"=="2" (
    call :SET_MODE "UNHIDE"
    goto SUBMENU
)
if /i "!CMD_KEY!"=="0" goto EXIT_APP
if /i "!CMD_KEY!"=="B" goto EXIT_APP

:MAIN_INVALID
echo.
echo   [ERR] Invalid choice. Please enter 1, 2, B, or 0.
echo.
pause
goto MAIN_MENU

:: ==========================================================================
::  SUBMENU (Shared for Hide and Unhide)
:: ==========================================================================
:SUBMENU
call :DRAW_HEADER "!MODE_TITLE! MENU"
echo.
echo   Active Mode: !MODE_TITLE! (!ATTR_FLAGS!)
echo.
echo    [1] !MODE_VERB! Everything in this folder
echo    [2] Select from list - Choose what to !MODE_LOW!
echo    [3] Drag ^& Drop / Type Path
echo.
call :DRAW_FOOTER "[B] Back to Main Menu   [0] Exit"
set "CHOICE="
set /p "CHOICE=  Select > "
if not defined CHOICE set /a "EMPTY_IN+=1"
if not defined CHOICE if !EMPTY_IN! GEQ 100 goto EXIT_APP
if defined CHOICE set "EMPTY_IN=0"
if not defined CHOICE goto SUB_INVALID
set "CMD_KEY=!CHOICE: =!"
if not defined CMD_KEY goto SUB_INVALID
if /i "!CMD_KEY!"=="1" goto OPT1_EVERYTHING
if /i "!CMD_KEY!"=="2" goto OPT2_INIT
if /i "!CMD_KEY!"=="3" goto OPT3_DRAG
if /i "!CMD_KEY!"=="B" goto MAIN_MENU
if /i "!CMD_KEY!"=="0" goto EXIT_APP

:SUB_INVALID
echo.
echo   [ERR] Invalid choice. Please enter 1, 2, 3, B, or 0.
echo.
pause
goto SUBMENU

:: ==========================================================================
::  OPTION 1 - HIDE / UNHIDE EVERYTHING IN THIS FOLDER
:: ==========================================================================
:OPT1_EVERYTHING
if "!CD:~1,2!"==":\" if "!CD:~3!"=="" goto OPT1_ROOT
call :BUILD_LIST
if "!LIST_FAIL!"=="1" goto LIST_FAIL_SCREEN
set "ALL_CNT=0"
call :LIST_FROM_FILE :COUNT_ONE "%SH_LISTFILE%"
if "!ALL_CNT!"=="0" goto OPT1_EMPTY
goto OPT1_PREVIEW

:LIST_FAIL_SCREEN
set "LAST_FAIL=1"
call :DRAW_HEADER "!MODE_TITLE! MENU"
echo.
echo   [ERR] Could not build the item list for this folder ^(the folder
echo         or the temporary folder "%SH_TEMPDIR%" is not readable /
echo         writable^). Nothing was changed.
echo.
pause
goto SUBMENU

:OPT1_ROOT
call :DRAW_HEADER "!MODE_TITLE! EVERYTHING"
echo.
echo   [ERR] This folder is the root of a drive. "Everything in this
echo         folder" is refused here so a whole drive cannot be changed
echo         by accident. Use [2] Select from list, or move the script
echo         into the folder you actually want to work on.
echo.
pause
goto SUBMENU

:OPT1_PREVIEW
call :DRAW_HEADER "!MODE_TITLE! EVERYTHING"
if /i "!MODE!"=="HIDE" (
    echo   You are about to HIDE ALL items here, except !SCRIPT!:
) else (
    echo   You are about to UNHIDE ALL items here:
)
call :DRAW_LEGEND
echo.
set "IDX=0"
call :LIST_FROM_FILE :OPT1_PREVIEW_ONE "%SH_LISTFILE%"
echo.
echo   Total items: !IDX!
echo.
call :DRAW_FOOTER "[Y] Yes   [N] No   [B] Back   [0] Exit"
set "CHOICE="
set /p "CHOICE=  Confirm > "
if not defined CHOICE set /a "EMPTY_IN+=1"
if not defined CHOICE if !EMPTY_IN! GEQ 100 goto EXIT_APP
if defined CHOICE set "EMPTY_IN=0"
if not defined CHOICE goto OPT1_INVALID
set "CMD_KEY=!CHOICE: =!"
if not defined CMD_KEY goto OPT1_INVALID
if /i "!CMD_KEY!"=="Y" goto OPT1_EXEC
if /i "!CMD_KEY!"=="N" goto SUBMENU
if /i "!CMD_KEY!"=="B" goto SUBMENU
if /i "!CMD_KEY!"=="0" goto EXIT_APP

:OPT1_INVALID
echo.
echo   [ERR] Invalid input. Please enter Y, N, B, or 0.
echo.
pause
goto OPT1_PREVIEW

:OPT1_EMPTY
call :DRAW_HEADER "!MODE_TITLE! EVERYTHING"
echo.
echo   [INFO] No files or folders found to !MODE_LOW! in this folder.
echo.
call :DRAW_FOOTER "[B] Back   [0] Exit"
set "CHOICE="
set /p "CHOICE=  Select > "
if not defined CHOICE set /a "EMPTY_IN+=1"
if not defined CHOICE if !EMPTY_IN! GEQ 100 goto EXIT_APP
if defined CHOICE set "EMPTY_IN=0"
if not defined CHOICE goto OPT1_EMPTY_ERR
set "CMD_KEY=!CHOICE: =!"
if /i "!CMD_KEY!"=="B" goto SUBMENU
if /i "!CMD_KEY!"=="0" goto EXIT_APP

:OPT1_EMPTY_ERR
echo.
echo   [ERR] Invalid input. Please enter B or 0.
echo.
pause
goto OPT1_EMPTY

:OPT1_EXEC
call :DRAW_HEADER "!MODE_TITLE! EVERYTHING - PROCESSING"
echo.
set "OK_COUNT=0"
set "FAIL_COUNT=0"
set "SKIP_COUNT=0"
call :LIST_FROM_FILE :OPT1_EXEC_ONE "%SH_LISTFILE%"
echo.
echo  --------------------------------------------------------------------------
set "LAST_FAIL=!FAIL_COUNT!"
echo   Completed: !OK_COUNT! item^(s^) !MODE_PAST!, !FAIL_COUNT! failed, !SKIP_COUNT! skipped.
echo  ==========================================================================
echo.
pause
goto SUBMENU

:: ==========================================================================
::  OPTION 2 - SELECT FROM LIST (Multi + Comma + Semicolon + Range + Toggle)
:: ==========================================================================
:OPT2_INIT
if defined ITEM_COUNT (
    for /l %%I in (1,1,!ITEM_COUNT!) do set "SEL_%%I="
)
call :BUILD_LIST
if "!LIST_FAIL!"=="1" goto LIST_FAIL_SCREEN
set "ALL_CNT=0"
call :LIST_FROM_FILE :COUNT_ONE "%SH_LISTFILE%"
set "ITEM_COUNT=!ALL_CNT!"
for /l %%I in (1,1,!ITEM_COUNT!) do set "SEL_%%I=0"
if "!ITEM_COUNT!"=="0" goto OPT2_EMPTY
goto OPT2_DRAW

:OPT2_EMPTY
call :DRAW_HEADER "SELECT FROM LIST - !MODE_TITLE!"
echo.
echo   [INFO] No files or folders found in this folder.
echo.
call :DRAW_FOOTER "[B] Back   [0] Exit"
set "CHOICE="
set /p "CHOICE=  Select > "
if not defined CHOICE set /a "EMPTY_IN+=1"
if not defined CHOICE if !EMPTY_IN! GEQ 100 goto EXIT_APP
if defined CHOICE set "EMPTY_IN=0"
if not defined CHOICE goto OPT2_EMPTY_ERR
set "CMD_KEY=!CHOICE: =!"
if /i "!CMD_KEY!"=="B" goto SUBMENU
if /i "!CMD_KEY!"=="0" goto EXIT_APP

:OPT2_EMPTY_ERR
echo.
echo   [ERR] Invalid input. Please enter B or 0.
echo.
pause
goto OPT2_EMPTY

:OPT2_DRAW
call :DRAW_HEADER "SELECT FROM LIST - !MODE_TITLE!"
call :DRAW_LEGEND
echo.
set "SEL_TOTAL=0"
set "IDX=0"
call :LIST_FROM_FILE :OPT2_DRAW_ONE "%SH_LISTFILE%"
echo.
echo   Selected: !SEL_TOTAL! / !ITEM_COUNT!
echo  --------------------------------------------------------------------------
echo   Type numbers to toggle: 1 3 5  or  1,3,5  or  1-3  or  1 3-5
echo   [A] Select All   [C] Clear   [Y] Process   [B] Back   [0] Exit
echo  ==========================================================================
echo.
set "SEL_IN="
set /p "SEL_IN=  Toggle / Command > "
if not defined SEL_IN set /a "EMPTY_IN+=1"
if not defined SEL_IN if !EMPTY_IN! GEQ 100 goto EXIT_APP
if defined SEL_IN set "EMPTY_IN=0"
if not defined SEL_IN goto OPT2_DRAW
set "CMD_KEY=!SEL_IN: =!"
if not defined CMD_KEY goto OPT2_DRAW

if /i "!CMD_KEY!"=="A" (
    for /l %%I in (1,1,!ITEM_COUNT!) do set "SEL_%%I=1"
    goto OPT2_DRAW
)
if /i "!CMD_KEY!"=="C" (
    for /l %%I in (1,1,!ITEM_COUNT!) do set "SEL_%%I=0"
    goto OPT2_DRAW
)
if /i "!CMD_KEY!"=="B" goto SUBMENU
if /i "!CMD_KEY!"=="0" goto EXIT_APP
if /i "!CMD_KEY!"=="Y" goto OPT2_CHECK_SEL

set "TOGGLED_ANY=0"
set "INVALID_ANY=0"
call :PARSE_SELECTION
if "!TOGGLED_ANY!"=="0" (
    echo.
    echo   [ERR] Invalid input or number out of range ^(1-!ITEM_COUNT!^).
    echo.
    pause
)
if "!TOGGLED_ANY!"=="1" if "!INVALID_ANY!"=="1" (
    echo.
    echo   [WARN] Some entries were invalid or out of range ^(1-!ITEM_COUNT!^)
    echo          and were ignored; the valid numbers were toggled.
    echo.
    pause
)
goto OPT2_DRAW

:OPT2_CHECK_SEL
set "SEL_TOTAL=0"
for /l %%I in (1,1,!ITEM_COUNT!) do (
    if "!SEL_%%I!"=="1" set /a "SEL_TOTAL+=1"
)
if "!SEL_TOTAL!"=="0" (
    echo.
    echo   [INFO] Nothing selected. Select at least one item first.
    echo.
    pause
    goto OPT2_DRAW
)
goto OPT2_CONFIRM

:OPT2_CONFIRM
call :DRAW_HEADER "CONFIRM SELECTION - !MODE_TITLE!"
call :DRAW_LEGEND
echo   Selected items to !MODE_LOW!:
echo.
set "SEL_TOTAL=0"
set "IDX=0"
call :LIST_FROM_FILE :OPT2_CONFIRM_ONE "%SH_LISTFILE%"
echo.
echo   Total selected: !SEL_TOTAL!
echo.
call :DRAW_FOOTER "[Y] Yes   [N] Back to list   [B] Back to menu   [0] Exit"
set "CHOICE="
set /p "CHOICE=  Confirm > "
if not defined CHOICE set /a "EMPTY_IN+=1"
if not defined CHOICE if !EMPTY_IN! GEQ 100 goto EXIT_APP
if defined CHOICE set "EMPTY_IN=0"
if not defined CHOICE goto OPT2_CONF_ERR
set "CMD_KEY=!CHOICE: =!"
if not defined CMD_KEY goto OPT2_CONF_ERR
if /i "!CMD_KEY!"=="Y" goto OPT2_EXEC
if /i "!CMD_KEY!"=="N" goto OPT2_DRAW
if /i "!CMD_KEY!"=="B" goto SUBMENU
if /i "!CMD_KEY!"=="0" goto EXIT_APP

:OPT2_CONF_ERR
echo.
echo   [ERR] Invalid input. Please enter Y, N, B, or 0.
echo.
pause
goto OPT2_CONFIRM

:OPT2_EXEC
call :DRAW_HEADER "!MODE_TITLE! SELECTED - PROCESSING"
echo.
set "OK_COUNT=0"
set "FAIL_COUNT=0"
set "SKIP_COUNT=0"
set "IDX=0"
call :LIST_FROM_FILE :OPT2_EXEC_ONE "%SH_LISTFILE%"
echo.
echo  --------------------------------------------------------------------------
set "LAST_FAIL=!FAIL_COUNT!"
echo   Completed: !OK_COUNT! item^(s^) !MODE_PAST!, !FAIL_COUNT! failed, !SKIP_COUNT! skipped.
echo  ==========================================================================
echo.
pause
goto SUBMENU

:: ==========================================================================
::  OPTION 3 - DRAG & DROP / TYPE PATH
:: ==========================================================================
:OPT3_DRAG
call :DRAW_HEADER "DRAG & DROP / PATH - !MODE_TITLE!"
echo.
echo   Drag files or folders here + Enter ^(one or many^),
echo   or type a path such as:
echo.
echo     "C:\MyFolder\File.txt"
echo.
call :DRAW_FOOTER "[B] Back   [0] Exit"
set "DROP="
set /p "DROP=  Drop here > "
if not defined DROP set /a "EMPTY_IN+=1"
if not defined DROP if !EMPTY_IN! GEQ 100 goto EXIT_APP
if defined DROP set "EMPTY_IN=0"
if not defined DROP goto OPT3_DRAG
set "CMD_KEY=!DROP: =!"
if not defined CMD_KEY goto OPT3_DRAG
if /i "!CMD_KEY!"=="B" goto SUBMENU
if /i "!CMD_KEY!"=="0" goto EXIT_APP

:: If single unquoted existing path (e.g. manual path with spaces or &), quote it
set "DROP_NOQ=!DROP:"=!"
if "!DROP_NOQ!"=="!DROP!" if exist "!DROP!" set DROP="!DROP!"

:OPT3_PREVIEW
call :DRAW_HEADER "PREVIEW PATHS - !MODE_TITLE!"
echo   Mode: !MODE_TITLE! (!ATTR_FLAGS!)
call :DRAW_LEGEND
echo.
>"%SH_ARGFILE%" echo(!DROP!
if errorlevel 1 goto OPT3_TEMP_FAIL
if not exist "%SH_ARGFILE%" goto OPT3_TEMP_FAIL
set "PRV_IDX=0"
call :LIST_FROM_FILE :PREVIEW_LIST
echo.
call :DRAW_FOOTER "[Y] Yes   [N] Drag again   [B] Back   [0] Exit"
set "CHOICE="
set /p "CHOICE=  Confirm > "
if not defined CHOICE set /a "EMPTY_IN+=1"
if not defined CHOICE if !EMPTY_IN! GEQ 100 goto EXIT_APP
if defined CHOICE set "EMPTY_IN=0"
if not defined CHOICE goto OPT3_PREV_ERR
set "CMD_KEY=!CHOICE: =!"
if not defined CMD_KEY goto OPT3_PREV_ERR
if /i "!CMD_KEY!"=="Y" goto OPT3_EXEC
if /i "!CMD_KEY!"=="N" goto OPT3_DRAG
if /i "!CMD_KEY!"=="B" goto SUBMENU
if /i "!CMD_KEY!"=="0" goto EXIT_APP

:OPT3_PREV_ERR
echo.
echo   [ERR] Invalid input. Please enter Y, N, B, or 0.
echo.
pause
goto OPT3_PREVIEW

:OPT3_TEMP_FAIL
set "LAST_FAIL=1"
echo.
echo   [ERR] Could not write the temporary file in "%SH_TEMPDIR%".
echo         Nothing was changed.
echo.
pause
goto SUBMENU

:OPT3_EXEC
call :DRAW_HEADER "!MODE_TITLE! PATHS - PROCESSING"
echo.
set "OK_COUNT=0"
set "FAIL_COUNT=0"
set "SKIP_COUNT=0"
>"%SH_ARGFILE%" echo(!DROP!
if errorlevel 1 goto OPT3_TEMP_FAIL
if not exist "%SH_ARGFILE%" goto OPT3_TEMP_FAIL
call :LIST_FROM_FILE :PROCESS_LIST
echo.
echo  --------------------------------------------------------------------------
set "LAST_FAIL=!FAIL_COUNT!"
echo   Completed: !OK_COUNT! item^(s^) !MODE_PAST!, !FAIL_COUNT! failed, !SKIP_COUNT! skipped.
echo  ==========================================================================
echo.
pause
goto SUBMENU

:: ==========================================================================
::  DROP ONTO ICON MODE (Launched with command-line file/folder arguments)
:: ==========================================================================
:DROP_MODE
call :DRAW_HEADER "DROP MODE"
call :DRAW_LEGEND
echo   Dropped items:
echo.
set "MODE=INSPECT"
set "PRV_IDX=0"
call :LIST_FROM_FILE :PREVIEW_LIST
echo.
echo  --------------------------------------------------------------------------
echo    [1] Hide them   - Make System + Hidden (+s +h)
echo    [2] Unhide them - Restore System + Hidden (-s -h)
echo    [B] Back to Main Menu   [0] Exit
echo  ==========================================================================
echo.
set "CHOICE="
set /p "CHOICE=  Select > "
if not defined CHOICE set /a "EMPTY_IN+=1"
if not defined CHOICE if !EMPTY_IN! GEQ 100 goto EXIT_APP
if defined CHOICE set "EMPTY_IN=0"
if not defined CHOICE goto DROP_MODE_ERR
set "CMD_KEY=!CHOICE: =!"
if not defined CMD_KEY goto DROP_MODE_ERR
if /i "!CMD_KEY!"=="1" (
    call :SET_MODE "HIDE"
    goto DROP_ICON_PREVIEW
)
if /i "!CMD_KEY!"=="2" (
    call :SET_MODE "UNHIDE"
    goto DROP_ICON_PREVIEW
)
if /i "!CMD_KEY!"=="B" goto MAIN_MENU
if /i "!CMD_KEY!"=="0" goto EXIT_APP

:DROP_MODE_ERR
echo.
echo   [ERR] Invalid choice. Please enter 1, 2, B, or 0.
echo.
pause
goto DROP_MODE

:DROP_ICON_PREVIEW
call :DRAW_HEADER "DROP PREVIEW - !MODE_TITLE!"
echo   Action: !MODE_TITLE! (!ATTR_FLAGS!)
call :DRAW_LEGEND
echo.
set "PRV_IDX=0"
call :LIST_FROM_FILE :PREVIEW_LIST
echo.
call :DRAW_FOOTER "[Y] Yes   [N] Back   [B] Back   [0] Exit"
set "CHOICE="
set /p "CHOICE=  Confirm > "
if not defined CHOICE set /a "EMPTY_IN+=1"
if not defined CHOICE if !EMPTY_IN! GEQ 100 goto EXIT_APP
if defined CHOICE set "EMPTY_IN=0"
if not defined CHOICE goto DROP_PREV_ERR
set "CMD_KEY=!CHOICE: =!"
if not defined CMD_KEY goto DROP_PREV_ERR
if /i "!CMD_KEY!"=="Y" goto DROP_ICON_EXEC
if /i "!CMD_KEY!"=="N" goto DROP_MODE
if /i "!CMD_KEY!"=="B" goto DROP_MODE
if /i "!CMD_KEY!"=="0" goto EXIT_APP

:DROP_PREV_ERR
echo.
echo   [ERR] Invalid input. Please enter Y, N, B, or 0.
echo.
pause
goto DROP_ICON_PREVIEW

:DROP_ICON_EXEC
call :DRAW_HEADER "DROP MODE - !MODE_TITLE! PROCESSING"
echo.
set "OK_COUNT=0"
set "FAIL_COUNT=0"
set "SKIP_COUNT=0"
call :LIST_FROM_FILE :PROCESS_LIST
echo.
echo  --------------------------------------------------------------------------
set "LAST_FAIL=!FAIL_COUNT!"
echo   Completed: !OK_COUNT! item^(s^) !MODE_PAST!, !FAIL_COUNT! failed, !SKIP_COUNT! skipped.
echo  ==========================================================================
echo.
pause
goto MAIN_MENU

:: ==========================================================================
::  SUBROUTINES
:: ==========================================================================

:DRAW_HEADER
set "HDR_TEXT=%~1"
cls
echo  ==========================================================================
echo   SYSTEM HIDE - !HDR_TEXT!
echo  ==========================================================================
echo.
echo   Folder: !CD!
echo  --------------------------------------------------------------------------
exit /b 0

:DRAW_LEGEND
echo   [X]=Selected [ ]=Not selected [H]=Hidden/System * [V]=Visible
    echo   [D]=Folder [F]=File [L]=Link ^(skipped, never followed^)
echo  --------------------------------------------------------------------------
exit /b 0

:DRAW_FOOTER
set "FTR_TEXT=%~1"
echo  --------------------------------------------------------------------------
echo   !FTR_TEXT!
echo  ==========================================================================
echo.
exit /b 0

:SET_MODE
if /i "%~1"=="HIDE" (
    set "MODE=HIDE"
    set "MODE_TITLE=HIDE"
    set "MODE_VERB=Hide"
    set "MODE_LOW=hide"
    set "MODE_PAST=hidden"
    set "ATTR_FLAGS=+s +h"
) else (
    set "MODE=UNHIDE"
    set "MODE_TITLE=UNHIDE"
    set "MODE_VERB=Unhide"
    set "MODE_LOW=unhide"
    set "MODE_PAST=unhidden"
    set "ATTR_FLAGS=-s -h"
)
exit /b 0

:GET_PATH_META
set "META_FULL=%~f1"
set "META_NAME=%~nx1"
set "META_ATTR=%~a1"
exit /b 0

:CHECK_HIDDEN
:: Detects Hidden attribute via attrib output (columns 0..10 before path)
:: Also detects Folder [D] vs File [F]
set "IS_HIDDEN=0"
set "IS_SYSTEM=0"
set "IS_LINK=0"
set "STAT_CODE=V"
set "STAT_TAG=[V]"
set "STAR_CHAR= "
set "ITEM_TYPE=F"
set "TYPE_TAG=[F]"
set "TRAIL_SLASH="
set "CHK_CLEAN=%~1"
if not defined CHK_CLEAN exit /b 1
if "!CHK_CLEAN:~-1!"=="\" if not "!CHK_CLEAN:~-2!"==":\" set "CHK_CLEAN=!CHK_CLEAN:~0,-1!"
call :GET_PATH_META "!CHK_CLEAN!"
if defined META_ATTR (
    if /i "!META_ATTR:~0,1!"=="d" (
        set "ITEM_TYPE=D"
        set "TYPE_TAG=[D]"
        set "TRAIL_SLASH=\"
    )
    if not "!META_ATTR:l=!"=="!META_ATTR!" (
        set "IS_LINK=1"
        set "ITEM_TYPE=L"
        set "TYPE_TAG=[L]"
    )
) else (
    if exist "!CHK_CLEAN!\" (
        set "ITEM_TYPE=D"
        set "TYPE_TAG=[D]"
        set "TRAIL_SLASH=\"
    )
)
for /f "eol=* delims=" %%A in ('attrib "!META_FULL!" 2^>nul') do (
    set "ATTR_LINE=%%A"
    set "ATTR_PART=!ATTR_LINE:~0,11!"
    if not "!ATTR_PART:H=!"=="!ATTR_PART!" set "IS_HIDDEN=1"
    if not "!ATTR_PART:S=!"=="!ATTR_PART!" set "IS_SYSTEM=1"
)
if "!IS_HIDDEN!"=="1" set "STAT_CODE=H"
if "!IS_SYSTEM!"=="1" set "STAT_CODE=H"
if "!STAT_CODE!"=="H" (
    set "STAT_TAG=[H]"
    set "STAR_CHAR=*"
)
exit /b 0

:APPLY_SINGLE
:: %~1 = full target path, %~2 = D or F, %~3 = display label
set "AP_FULL=%~1"
set "AP_TYPE=%~2"
set "AP_LABEL=%~3"
if "!AP_FULL:~-1!"=="\" if not "!AP_FULL:~-2!"==":\" set "AP_FULL=!AP_FULL:~0,-1!"
if "!AP_LABEL:~-1!"=="\" if not "!AP_LABEL:~-2!"==":\" set "AP_LABEL=!AP_LABEL:~0,-1!"

if /i "!AP_TYPE!"=="L" (
    echo   [SKIP] * !AP_LABEL! [Link - not followed]
    set /a "SKIP_COUNT+=1"
    exit /b 0
)

:: Remember the script's exact Hidden/System state before hiding a
:: folder, so it can be restored exactly (not just un-hidden).
set "SELF_WAS_HIDDEN=0"
set "SELF_WAS_SYSTEM=0"
set "SELF_READ_OK=0"
set "SELF_AFFECTED=0"
if /i "!MODE!"=="HIDE" if /i "!AP_TYPE!"=="D" (
    set "META_FULL=!AP_FULL!"
    call :CHECK_SCRIPT_ANCESTOR
    set "SELF_AFFECTED=!IS_SCRIPT_ANCESTOR!"
    if "!SELF_AFFECTED!"=="1" (
        for /f "eol=* delims=" %%S in ('attrib "!SCRIPT_FULL!" 2^>nul') do (
            set "SELF_READ_OK=1"
            set "SELF_LINE=%%S"
            set "SELF_PART=!SELF_LINE:~0,11!"
            if not "!SELF_PART:H=!"=="!SELF_PART!" set "SELF_WAS_HIDDEN=1"
            if not "!SELF_PART:S=!"=="!SELF_PART!" set "SELF_WAS_SYSTEM=1"
        )
    )
)

set "AP_FAIL=0"
if /i "!AP_TYPE!"=="D" (
    attrib !ATTR_FLAGS! "!AP_FULL!" >nul 2>&1
    if errorlevel 1 set "AP_FAIL=1"
    rem Contents only if the folder is readable and not empty. An
    rem unreadable folder is a failure, never a silent [OK]; an empty
    rem readable folder is fine (attrib on an empty wildcard would
    rem report "File not found", which is not a real failure).
    dir /a "!AP_FULL!" >nul 2>&1
    if errorlevel 1 (
        set "AP_FAIL=1"
    ) else (
        set "HAS_ITEM=0"
        for /f "eol=* delims=" %%X in ('dir /a /b "!AP_FULL!" 2^>nul') do set "HAS_ITEM=1"
        if "!HAS_ITEM!"=="1" (
            attrib !ATTR_FLAGS! "!AP_FULL!\*" /s /d >nul 2>&1
            if errorlevel 1 set "AP_FAIL=1"
        )
    )
    rem Restore the script's exact previous state only when this folder
    rem actually contains the script, and only when that state was read
    rem successfully - never clear attributes on a guess.
    set "RESTORE_FAIL=0"
    if "!SELF_AFFECTED!"=="1" if "!SELF_READ_OK!"=="1" (
        attrib -s -h "!SCRIPT_FULL!" >nul 2>&1
        if errorlevel 1 set "RESTORE_FAIL=1"
        if "!SELF_WAS_SYSTEM!"=="1" attrib +s "!SCRIPT_FULL!" >nul 2>&1
        if "!SELF_WAS_SYSTEM!"=="1" if errorlevel 1 set "RESTORE_FAIL=1"
        if "!SELF_WAS_HIDDEN!"=="1" attrib +h "!SCRIPT_FULL!" >nul 2>&1
        if "!SELF_WAS_HIDDEN!"=="1" if errorlevel 1 set "RESTORE_FAIL=1"
    )
    if "!RESTORE_FAIL!"=="1" (
        echo   [WARN] Could not restore the script's own previous attributes.
        set "AP_FAIL=1"
    )
    if "!SELF_AFFECTED!"=="1" if "!SELF_READ_OK!"=="0" echo   [WARN] Could not read the script's previous attributes; left as-is.
    if "!AP_FAIL!"=="1" (
        echo   [FAIL] * !AP_LABEL!\
        set /a "FAIL_COUNT+=1"
    ) else (
        echo   [OK] * !AP_LABEL!\
        set /a "OK_COUNT+=1"
    )
) else (
    attrib !ATTR_FLAGS! "!AP_FULL!" >nul 2>&1
    if errorlevel 1 (
        echo   [FAIL] * !AP_LABEL!
        set /a "FAIL_COUNT+=1"
    ) else (
        echo   [OK] * !AP_LABEL!
        set /a "OK_COUNT+=1"
    )
)
exit /b 0

:PARSE_SELECTION
:: Parses SEL_IN supporting: 2 | 1 3 5 | 1,3,5 | 1;3;5 | 1-3 | 1 3-5 | 1,3-5
set "WORK=!SEL_IN:"= !"
set "WORK=!WORK:,= !"
set "WORK=!WORK:;= !"

:COLLAPSE_HYPHEN_SPACES
set "PREV_WORK=!WORK!"
set "WORK=!WORK: -=-!"
set "WORK=!WORK:- =-!"
if not "!WORK!"=="!PREV_WORK!" goto COLLAPSE_HYPHEN_SPACES

:SEL_TOKEN_LOOP
for /f "tokens=1*" %%A in ("!WORK!") do (
    call :HANDLE_SEL_TOKEN "%%A"
    set "WORK=%%B"
    if defined WORK goto SEL_TOKEN_LOOP
)
exit /b 0

:HANDLE_SEL_TOKEN
set "TOK=%~1"
if not defined TOK exit /b 0
if "!TOK:~0,1!"=="-" goto TOK_INVALID
if "!TOK:~-1!"=="-" goto TOK_INVALID
if not "!TOK:--=!"=="!TOK!" goto TOK_INVALID
for /f "tokens=1,2,3 delims=-" %%P in ("!TOK!") do (
    if not "%%R"=="" set "INVALID_ANY=1"
    if "%%R"=="" if "%%Q"=="" (
        call :VALIDATE_INT "%%P" V_ONE
        if !V_ONE! LSS 1 set "INVALID_ANY=1"
        if !V_ONE! GTR !ITEM_COUNT! set "INVALID_ANY=1"
        if !V_ONE! GEQ 1 if !V_ONE! LEQ !ITEM_COUNT! call :TOGGLE_ONE !V_ONE!
    )
    if "%%R"=="" if not "%%Q"=="" (
        call :VALIDATE_INT "%%P" V_START
        call :VALIDATE_INT "%%Q" V_END
        if !V_START! LSS 1 set "INVALID_ANY=1"
        if !V_END! LSS 1 set "INVALID_ANY=1"
        if !V_START! GTR !ITEM_COUNT! set "INVALID_ANY=1"
        if !V_END! GTR !ITEM_COUNT! set "INVALID_ANY=1"
        if !V_START! GEQ 0 if !V_END! GEQ 0 (
            if !V_START! GTR !V_END! (
                set "V_TMP=!V_START!"
                set "V_START=!V_END!"
                set "V_END=!V_TMP!"
            )
            if !V_END! GEQ 1 if !V_START! LEQ !ITEM_COUNT! (
                if !V_START! LSS 1 set "V_START=1"
                if !V_END! GTR !ITEM_COUNT! set "V_END=!ITEM_COUNT!"
                for /l %%K in (!V_START!,1,!V_END!) do call :TOGGLE_ONE %%K
            )
        )
    )
)
exit /b 0
:TOK_INVALID
set "INVALID_ANY=1"
exit /b 0

:VALIDATE_INT
set "%~2=-1"
set "V_STR=%~1"
if not defined V_STR exit /b 1
set "V_REM=!V_STR!"
for %%D in (0 1 2 3 4 5 6 7 8 9) do (
    if defined V_REM set "V_REM=!V_REM:%%D=!"
)
if defined V_REM exit /b 1

:STRIP_LEADING_ZERO
if "!V_STR:~0,1!"=="0" if not "!V_STR:~1!"=="" (
    set "V_STR=!V_STR:~1!"
    goto STRIP_LEADING_ZERO
)
if not "!V_STR:~6!"=="" exit /b 1
set /a "%~2=!V_STR!"
exit /b 0

:TOGGLE_ONE
if "!SEL_%~1!"=="1" (
    set "SEL_%~1=0"
) else (
    set "SEL_%~1=1"
)
set "TOGGLED_ANY=1"
exit /b 0

:: ==========================================================================
::  LIST ITEM SUBROUTINES
::  Each is called by :LIST_FROM_FILE with delayed expansion DISABLED, so
::  the raw name/path (with &, spaces, ! or a leading ;) is captured intact
::  in P_RAW first. Only then is delayed expansion enabled inside a paired
::  setlocal/endlocal, and the counters are exported on the endlocal line.
::  No setlocal is ever left open, so menu input keeps working afterwards.
:: ==========================================================================

:BUILD_LIST
rem A failed listing must never look like an empty folder: check the
rem folder is readable (dir /a lists . and .. even when empty) and
rem that the list file was really created.
set "LIST_FAIL=0"
dir /a >nul 2>&1
if errorlevel 1 set "LIST_FAIL=1"
dir /a /b > "%SH_LISTFILE%" 2>nul
if not exist "%SH_LISTFILE%" set "LIST_FAIL=1"
exit /b 0

:COUNT_ONE
set "P_RAW=%LIST_ITEM%"
setlocal EnableDelayedExpansion
if /i "!MODE!"=="HIDE" if /i "!P_RAW!"=="!SCRIPT!" goto COUNT_ONE_DONE
set /a "ALL_CNT+=1"
:COUNT_ONE_DONE
endlocal & set "ALL_CNT=%ALL_CNT%"
exit /b 0

:OPT1_PREVIEW_ONE
set "P_RAW=%LIST_ITEM%"
setlocal EnableDelayedExpansion
if /i "!MODE!"=="HIDE" if /i "!P_RAW!"=="!SCRIPT!" goto OPT1_PREVIEW_DONE
set /a "IDX+=1"
call :CHECK_HIDDEN "!P_RAW!"
echo    [!IDX!] !STAT_TAG! !TYPE_TAG! !STAR_CHAR! !P_RAW!!TRAIL_SLASH!
:OPT1_PREVIEW_DONE
endlocal & set "IDX=%IDX%"
exit /b 0

:OPT1_EXEC_ONE
set "P_RAW=%LIST_ITEM%"
setlocal EnableDelayedExpansion
if /i "!MODE!"=="HIDE" if /i "!P_RAW!"=="!SCRIPT!" goto OPT1_EXEC_DONE
call :CHECK_HIDDEN "!P_RAW!"
call :APPLY_SINGLE "!META_FULL!" "!ITEM_TYPE!" "!P_RAW!"
:OPT1_EXEC_DONE
endlocal & set "OK_COUNT=%OK_COUNT%" & set "FAIL_COUNT=%FAIL_COUNT%" & set "SKIP_COUNT=%SKIP_COUNT%"
exit /b 0

:OPT2_DRAW_ONE
set "P_RAW=%LIST_ITEM%"
setlocal EnableDelayedExpansion
if /i "!MODE!"=="HIDE" if /i "!P_RAW!"=="!SCRIPT!" goto OPT2_DRAW_DONE
set /a "IDX+=1"
call :CHECK_HIDDEN "!P_RAW!"
set "SEL_CUR=0"
for %%I in (!IDX!) do set "SEL_CUR=!SEL_%%I!"
if "!SEL_CUR!"=="1" (
    set "MARK=[X]"
    set /a "SEL_TOTAL+=1"
) else (
    set "MARK=[ ]"
)
set "PAD="
if !ITEM_COUNT! GEQ 10 if !IDX! LSS 10 set "PAD= "
echo    !MARK! [!IDX!]!PAD! !STAT_TAG! !TYPE_TAG! !STAR_CHAR! !P_RAW!!TRAIL_SLASH!
:OPT2_DRAW_DONE
endlocal & set "IDX=%IDX%" & set "SEL_TOTAL=%SEL_TOTAL%"
exit /b 0

:OPT2_CONFIRM_ONE
set "P_RAW=%LIST_ITEM%"
setlocal EnableDelayedExpansion
if /i "!MODE!"=="HIDE" if /i "!P_RAW!"=="!SCRIPT!" goto OPT2_CONFIRM_DONE
set /a "IDX+=1"
set "SEL_CUR=0"
for %%I in (!IDX!) do set "SEL_CUR=!SEL_%%I!"
if not "!SEL_CUR!"=="1" goto OPT2_CONFIRM_DONE
set /a "SEL_TOTAL+=1"
call :CHECK_HIDDEN "!P_RAW!"
set "PAD="
if !ITEM_COUNT! GEQ 10 if !IDX! LSS 10 set "PAD= "
echo    [X] [!IDX!]!PAD! !STAT_TAG! !TYPE_TAG! !STAR_CHAR! !P_RAW!!TRAIL_SLASH!
:OPT2_CONFIRM_DONE
endlocal & set "IDX=%IDX%" & set "SEL_TOTAL=%SEL_TOTAL%"
exit /b 0

:OPT2_EXEC_ONE
set "P_RAW=%LIST_ITEM%"
setlocal EnableDelayedExpansion
if /i "!MODE!"=="HIDE" if /i "!P_RAW!"=="!SCRIPT!" goto OPT2_EXEC_DONE
set /a "IDX+=1"
set "SEL_CUR=0"
for %%I in (!IDX!) do set "SEL_CUR=!SEL_%%I!"
if not "!SEL_CUR!"=="1" goto OPT2_EXEC_DONE
call :CHECK_HIDDEN "!P_RAW!"
call :APPLY_SINGLE "!META_FULL!" "!ITEM_TYPE!" "!P_RAW!"
:OPT2_EXEC_DONE
endlocal & set "IDX=%IDX%" & set "OK_COUNT=%OK_COUNT%" & set "FAIL_COUNT=%FAIL_COUNT%" & set "SKIP_COUNT=%SKIP_COUNT%"
exit /b 0

:: ==========================================================================
::  PREVIEW / PROCESS for typed or dropped paths.
::  Arguments are consumed with exactly ONE shift per item. Each item runs
::  in its own paired setlocal/endlocal; counters and the preview index
::  are exported on the endlocal line, so nothing accumulates or is lost.
:: ==========================================================================

:PREVIEW_LIST
:PREVIEW_LOOP
if "%~1"=="" exit /b 0
set "P_RAW=%~1"
shift
setlocal EnableDelayedExpansion
set /a "PRV_IDX+=1"
if "!P_RAW:~-1!"=="\" if not "!P_RAW:~-2!"==":\" set "P_RAW=!P_RAW:~0,-1!"
call :GET_PATH_META "!P_RAW!"
call :ROOT_CHECK
if "!IS_ROOT!"=="1" (
    echo    [!PRV_IDX!] [SKIP] !META_FULL! [Drive root]
    goto PREVIEW_ITEM_DONE
)
if /i "!MODE!"=="HIDE" if /i "!META_FULL!"=="!SCRIPT_FULL!" (
    echo    [!PRV_IDX!] [SKIP] !META_FULL! [Script protected]
    goto PREVIEW_ITEM_DONE
)
call :CHECK_SCRIPT_ANCESTOR
if /i "!MODE!"=="HIDE" if "!IS_SCRIPT_ANCESTOR!"=="1" (
    echo    [!PRV_IDX!] [SKIP] !META_FULL! [Script folder protected]
    goto PREVIEW_ITEM_DONE
)
if not exist "!P_RAW!" (
    echo    [!PRV_IDX!] [ERR]  Not found: !P_RAW!
    goto PREVIEW_ITEM_DONE
)
call :CHECK_HIDDEN "!P_RAW!"
echo    [!PRV_IDX!] !STAT_TAG! !TYPE_TAG! !STAR_CHAR! !META_FULL!!TRAIL_SLASH!
:PREVIEW_ITEM_DONE
endlocal & set "PRV_IDX=%PRV_IDX%"
goto PREVIEW_LOOP

:PROCESS_LIST
:PROC_LOOP
if "%~1"=="" exit /b 0
set "P_RAW=%~1"
shift
setlocal EnableDelayedExpansion
if "!P_RAW:~-1!"=="\" if not "!P_RAW:~-2!"==":\" set "P_RAW=!P_RAW:~0,-1!"
call :GET_PATH_META "!P_RAW!"
call :ROOT_CHECK
if "!IS_ROOT!"=="1" (
    echo   [SKIP] !META_FULL! [Drive root]
    set /a "SKIP_COUNT+=1"
    goto PROC_ITEM_DONE
)
if /i "!MODE!"=="HIDE" if /i "!META_FULL!"=="!SCRIPT_FULL!" (
    echo   [SKIP] !META_FULL! [Script protected]
    set /a "SKIP_COUNT+=1"
    goto PROC_ITEM_DONE
)
call :CHECK_SCRIPT_ANCESTOR
if /i "!MODE!"=="HIDE" if "!IS_SCRIPT_ANCESTOR!"=="1" (
    echo   [SKIP] !META_FULL! [Script folder protected]
    set /a "SKIP_COUNT+=1"
    goto PROC_ITEM_DONE
)
if not exist "!P_RAW!" (
    echo   [ERR] Not found: !P_RAW!
    set /a "FAIL_COUNT+=1"
    goto PROC_ITEM_DONE
)
call :CHECK_HIDDEN "!P_RAW!"
call :APPLY_SINGLE "!META_FULL!" "!ITEM_TYPE!" "!META_FULL!"
:PROC_ITEM_DONE
endlocal & set "OK_COUNT=%OK_COUNT%" & set "FAIL_COUNT=%FAIL_COUNT%" & set "SKIP_COUNT=%SKIP_COUNT%"
goto PROC_LOOP

:CHECK_SCRIPT_ANCESTOR
:: Uses META_FULL. Sets IS_SCRIPT_ANCESTOR=1 when META_FULL is the
:: script's own folder or any folder above it - hiding it would hide
:: the script itself, whatever the script file's own attributes are.
set "IS_SCRIPT_ANCESTOR=0"
set "WALK_DIR=!SCRIPT_DIR!"
if "!WALK_DIR:~-1!"=="\" if not "!WALK_DIR:~-2!"==":\" set "WALK_DIR=!WALK_DIR:~0,-1!"
:ANCESTOR_LOOP
if /i "!WALK_DIR!"=="!META_FULL!" set "IS_SCRIPT_ANCESTOR=1"
if "!IS_SCRIPT_ANCESTOR!"=="1" exit /b 0
for %%A in ("!WALK_DIR!") do set "PARENT_DIR=%%~dpA"
if "!PARENT_DIR:~-1!"=="\" if not "!PARENT_DIR:~-2!"==":\" set "PARENT_DIR=!PARENT_DIR:~0,-1!"
if /i "!PARENT_DIR!"=="!WALK_DIR!" exit /b 0
set "WALK_DIR=!PARENT_DIR!"
goto ANCESTOR_LOOP

:ROOT_CHECK
:: Uses META_FULL (already normalized by %~f, so C:\. , C:\folder\.. and
:: C: at a root all collapse to the root form). Sets IS_ROOT=1 for a
:: drive root (X:\) or a UNC share root (\\server\share).
set "IS_ROOT=0"
set "ROOT_PATH=!META_FULL!"
if /i "!ROOT_PATH:~0,8!"=="\\?\UNC\" set "ROOT_PATH=\\!ROOT_PATH:~8!"
if /i "!ROOT_PATH:~0,8!"=="\\.\UNC\" set "ROOT_PATH=\\!ROOT_PATH:~8!"
if "!ROOT_PATH:~0,4!"=="\\?\" set "ROOT_PATH=!ROOT_PATH:~4!"
if "!ROOT_PATH:~0,4!"=="\\.\" set "ROOT_PATH=!ROOT_PATH:~4!"
if "!ROOT_PATH:~1,2!"==":\" if "!ROOT_PATH:~3!"=="" set "IS_ROOT=1"
if "!ROOT_PATH:~0,2!"=="\\" (
    set "UNC_REST=!ROOT_PATH:~2!"
    if "!UNC_REST:~-1!"=="\" set "UNC_REST=!UNC_REST:~0,-1!"
    for /f "tokens=1,2,3 delims=\" %%A in ("!UNC_REST!") do (
        if not "%%B"=="" if "%%C"=="" set "IS_ROOT=1"
    )
)
exit /b 0

:LIST_FROM_FILE
:: %1 = subroutine label called for each line. %2 = file (default: the
:: stashed-arguments file). Runs with delayed expansion DISABLED while
:: reading, so "!" in paths is never corrupted; eol=* keeps names that
:: start with ";" visible. Counters are exported on the endlocal line.
set "LIST_FILE=%SH_ARGFILE%"
if not "%~2"=="" set "LIST_FILE=%~2"
if not exist "%LIST_FILE%" (
    set "LIST_FAIL=1"
    exit /b 0
)
setlocal DisableDelayedExpansion
if "%~2"=="" (
    rem Argument file: each line already holds quoted path(s).
    for /f "usebackq eol=* delims=" %%A in ("%LIST_FILE%") do call %1 %%A
) else (
    rem Directory listing: pass each bare name through the environment,
    rem not as a call argument, so a name containing %VAR% is never
    rem re-expanded by the call, and spaces / & / ! survive intact.
    for /f "usebackq eol=* delims=" %%A in ("%LIST_FILE%") do (
        set "LIST_ITEM=%%A"
        call %1
    )
)
endlocal & set "OK_COUNT=%OK_COUNT%" & set "FAIL_COUNT=%FAIL_COUNT%" & set "SKIP_COUNT=%SKIP_COUNT%" & set "PRV_IDX=%PRV_IDX%" & set "ALL_CNT=%ALL_CNT%" & set "IDX=%IDX%" & set "SEL_TOTAL=%SEL_TOTAL%"
exit /b 0

:EXIT_APP
del "%SH_ARGFILE%" >nul 2>&1
del "%SH_LISTFILE%" >nul 2>&1
cls
if "!PUSHED!"=="1" popd
color
title Command Prompt
endlocal & set "SH_EXIT=%LAST_FAIL%"
if defined OLD_CP chcp %OLD_CP% >nul
if "%SH_EXIT%"=="0" exit /b 0
exit /b 1
