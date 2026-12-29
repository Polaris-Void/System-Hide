@echo off 2>nul
:: --- Stash command-line arguments (icon drop) while delayed expansion is
::     still OFF, so paths containing &, spaces and ! survive intact. The
::     quoted arguments are replayed from this file in DROP mode; lines read
::     by for /f under disabled delayed expansion are never corrupted. ---
set "SH_ARGFILE=%TEMP%\~sh_args_%RANDOM%%RANDOM%.tmp"
if "%~1"=="" goto SH_STASH_DONE
set "SH_DROPPED=1"
:SH_STASH_LOOP
>>"%SH_ARGFILE%" echo "%~1"
shift
if not "%~1"=="" goto SH_STASH_LOOP
:SH_STASH_DONE
chcp 65001 >nul
title System Hide
color 0A
mode con: cols=78 lines=32
setlocal EnableExtensions EnableDelayedExpansion
cd /d "%~dp0"
set "SCRIPT=%~nx0"
set "SCRIPT_FULL=%~f0"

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
set "ALL_CNT=0"
for /f "delims=" %%F in ('dir /a /b 2^>nul') do (
    set "SKIP_THIS=0"
    if /i "!MODE!"=="HIDE" if /i "%%F"=="!SCRIPT!" set "SKIP_THIS=1"
    if "!SKIP_THIS!"=="0" set /a "ALL_CNT+=1"
)
if "!ALL_CNT!"=="0" goto OPT1_EMPTY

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
for /f "delims=" %%F in ('dir /a /b 2^>nul') do (
    set "SKIP_THIS=0"
    if /i "!MODE!"=="HIDE" if /i "%%F"=="!SCRIPT!" set "SKIP_THIS=1"
    if "!SKIP_THIS!"=="0" (
        set /a "IDX+=1"
        set "CUR_ITEM=%%F"
        call :CHECK_HIDDEN "%%F"
        echo    [!IDX!] !STAT_TAG! !TYPE_TAG! !STAR_CHAR! !CUR_ITEM!!TRAIL_SLASH!
    )
)
echo.
echo   Total items: !IDX!
echo.
call :DRAW_FOOTER "[Y] Yes   [N] No   [B] Back   [0] Exit"
set "CHOICE="
set /p "CHOICE=  Confirm > "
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
for /f "delims=" %%F in ('dir /a /b 2^>nul') do (
    set "SKIP_THIS=0"
    if /i "!MODE!"=="HIDE" if /i "%%F"=="!SCRIPT!" set "SKIP_THIS=1"
    if "!SKIP_THIS!"=="0" (
        call :CHECK_HIDDEN "%%F"
        call :APPLY_SINGLE "%%~fF" "!ITEM_TYPE!" "%%F"
    )
)
echo.
echo  --------------------------------------------------------------------------
echo   Completed: !OK_COUNT! item^(s^) !MODE_PAST!, !FAIL_COUNT! failed.
echo  ==========================================================================
echo.
pause
goto SUBMENU

:: ==========================================================================
::  OPTION 2 - SELECT FROM LIST (Multi + Comma + Semicolon + Range + Toggle)
:: ==========================================================================
:OPT2_INIT
if defined ITEM_COUNT (
    for /l %%I in (1,1,!ITEM_COUNT!) do (
        set "ITEM_%%I="
        set "SEL_%%I="
        set "STAT_%%I="
        set "TYPE_%%I="
        set "STAR_%%I="
        set "SLASH_%%I="
    )
)
set "ITEM_COUNT=0"
for /f "delims=" %%F in ('dir /a /b 2^>nul') do (
    set "SKIP_THIS=0"
    if /i "!MODE!"=="HIDE" if /i "%%F"=="!SCRIPT!" set "SKIP_THIS=1"
    if "!SKIP_THIS!"=="0" (
        set /a "ITEM_COUNT+=1"
        call :CHECK_HIDDEN "%%F"
        set "ITEM_!ITEM_COUNT!=%%F"
        set "SEL_!ITEM_COUNT!=0"
        set "STAT_!ITEM_COUNT!=!STAT_CODE!"
        set "TYPE_!ITEM_COUNT!=!ITEM_TYPE!"
        set "STAR_!ITEM_COUNT!=!STAR_CHAR!"
        set "SLASH_!ITEM_COUNT!=!TRAIL_SLASH!"
    )
)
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
for /l %%I in (1,1,!ITEM_COUNT!) do (
    if "!SEL_%%I!"=="1" (
        set "MARK=[X]"
        set /a "SEL_TOTAL+=1"
    ) else (
        set "MARK=[ ]"
    )
    set "PAD="
    if !ITEM_COUNT! GEQ 10 if %%I LSS 10 set "PAD= "
    echo    !MARK! [%%I]!PAD! [!STAT_%%I!] [!TYPE_%%I!] !STAR_%%I! !ITEM_%%I!!SLASH_%%I!
)
echo.
echo   Selected: !SEL_TOTAL! / !ITEM_COUNT!
echo  --------------------------------------------------------------------------
echo   Type numbers to toggle: 1 3 5  or  1,3,5  or  1-3  or  1 3-5
echo   [A] Select All   [C] Clear   [Y] Process   [B] Back   [0] Exit
echo  ==========================================================================
echo.
set "SEL_IN="
set /p "SEL_IN=  Toggle / Command > "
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
call :PARSE_SELECTION
if "!TOGGLED_ANY!"=="0" (
    echo.
    echo   [ERR] Invalid input or number out of range ^(1-!ITEM_COUNT!^).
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
for /l %%I in (1,1,!ITEM_COUNT!) do (
    if "!SEL_%%I!"=="1" (
        set /a "SEL_TOTAL+=1"
        set "PAD="
        if !ITEM_COUNT! GEQ 10 if %%I LSS 10 set "PAD= "
        echo    [X] [%%I]!PAD! [!STAT_%%I!] [!TYPE_%%I!] !STAR_%%I! !ITEM_%%I!!SLASH_%%I!
    )
)
echo.
echo   Total selected: !SEL_TOTAL!
echo.
call :DRAW_FOOTER "[Y] Yes   [N] Back to list   [B] Back to menu   [0] Exit"
set "CHOICE="
set /p "CHOICE=  Confirm > "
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
for /l %%I in (1,1,!ITEM_COUNT!) do (
    if "!SEL_%%I!"=="1" (
        call :GET_PATH_META "!ITEM_%%I!"
        call :APPLY_SINGLE "!META_FULL!" "!TYPE_%%I!" "!ITEM_%%I!"
    )
)
echo.
echo  --------------------------------------------------------------------------
echo   Completed: !OK_COUNT! item^(s^) !MODE_PAST!, !FAIL_COUNT! failed.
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
call :LIST_FROM_FILE :PREVIEW_LIST
echo.
call :DRAW_FOOTER "[Y] Yes   [N] Drag again   [B] Back   [0] Exit"
set "CHOICE="
set /p "CHOICE=  Confirm > "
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

:OPT3_EXEC
call :DRAW_HEADER "!MODE_TITLE! PATHS - PROCESSING"
echo.
set "OK_COUNT=0"
set "FAIL_COUNT=0"
>"%SH_ARGFILE%" echo(!DROP!
call :LIST_FROM_FILE :PROCESS_LIST
echo.
echo  --------------------------------------------------------------------------
echo   Completed: !OK_COUNT! item^(s^) !MODE_PAST!, !FAIL_COUNT! failed.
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
call :LIST_FROM_FILE :PREVIEW_LIST
echo.
call :DRAW_FOOTER "[Y] Yes   [N] Back   [B] Back   [0] Exit"
set "CHOICE="
set /p "CHOICE=  Confirm > "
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
call :LIST_FROM_FILE :PROCESS_LIST
echo.
echo  --------------------------------------------------------------------------
echo   Completed: !OK_COUNT! item^(s^) !MODE_PAST!, !FAIL_COUNT! failed.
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
echo   [X]=Selected [ ]=Not selected [H]=Hidden * [V]=Visible [D]=Folder [F]=File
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
) else (
    if exist "!CHK_CLEAN!\" (
        set "ITEM_TYPE=D"
        set "TYPE_TAG=[D]"
        set "TRAIL_SLASH=\"
    )
)
for /f "delims=" %%A in ('attrib "!META_FULL!" 2^>nul') do (
    set "ATTR_LINE=%%A"
    set "ATTR_PART=!ATTR_LINE:~0,11!"
    if not "!ATTR_PART:H=!"=="!ATTR_PART!" (
        set "IS_HIDDEN=1"
        set "STAT_CODE=H"
        set "STAT_TAG=[H]"
        set "STAR_CHAR=*"
    )
)
exit /b 0

:APPLY_SINGLE
:: %~1 = full target path, %~2 = D or F, %~3 = display label
set "AP_FULL=%~1"
set "AP_TYPE=%~2"
set "AP_LABEL=%~3"
if "!AP_FULL:~-1!"=="\" if not "!AP_FULL:~-2!"==":\" set "AP_FULL=!AP_FULL:~0,-1!"
if "!AP_LABEL:~-1!"=="\" if not "!AP_LABEL:~-2!"==":\" set "AP_LABEL=!AP_LABEL:~0,-1!"

:: Track if script itself was visible before hiding a folder
set "SELF_WAS_HIDDEN=0"
if /i "!MODE!"=="HIDE" (
    for /f "delims=" %%S in ('attrib "!SCRIPT_FULL!" 2^>nul') do (
        set "SELF_LINE=%%S"
        set "SELF_PART=!SELF_LINE:~0,11!"
        if not "!SELF_PART:H=!"=="!SELF_PART!" set "SELF_WAS_HIDDEN=1"
    )
)

set "AP_FAIL=0"
if /i "!AP_TYPE!"=="D" (
    attrib !ATTR_FLAGS! "!AP_FULL!" >nul 2>&1
    if errorlevel 1 set "AP_FAIL=1"
    rem Contents only if the folder is not empty: attrib on an empty
    rem wildcard reports "File not found", which is not a real failure.
    dir /a /b "!AP_FULL!" >nul 2>&1
    if not errorlevel 1 (
        attrib !ATTR_FLAGS! "!AP_FULL!\*" /s /d >nul 2>&1
        if errorlevel 1 set "AP_FAIL=1"
    )
    if /i "!MODE!"=="HIDE" if "!SELF_WAS_HIDDEN!"=="0" (
        attrib -s -h "!SCRIPT_FULL!" >nul 2>&1
        if errorlevel 1 set "AP_FAIL=1"
    )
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
if "!TOK:~0,1!"=="-" exit /b 0
if "!TOK:~-1!"=="-" exit /b 0
if not "!TOK:--=!"=="!TOK!" exit /b 0
for /f "tokens=1,2,3 delims=-" %%P in ("!TOK!") do (
    if not "%%R"=="" exit /b 0
    if "%%Q"=="" (
        call :VALIDATE_INT "%%P" V_ONE
        if !V_ONE! GEQ 1 if !V_ONE! LEQ !ITEM_COUNT! call :TOGGLE_ONE !V_ONE!
    ) else (
        call :VALIDATE_INT "%%P" V_START
        call :VALIDATE_INT "%%Q" V_END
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

:PREVIEW_LIST
set "PRV_IDX=0"
:PREVIEW_LOOP
if "%~1"=="" exit /b 0
set /a "PRV_IDX+=1"
set "P_RAW=%~1"
shift
setlocal EnableDelayedExpansion
if "!P_RAW:~-1!"=="\" if not "!P_RAW:~-2!"==":\" set "P_RAW=!P_RAW:~0,-1!"
call :GET_PATH_META "!P_RAW!"
if "!P_RAW:~-2!"==":\" (
    echo    [!PRV_IDX!] [SKIP] !P_RAW! [Drive root]
    shift
    goto PREVIEW_LOOP
)
if /i "!MODE!"=="HIDE" if /i "!META_NAME!"=="!SCRIPT!" (
    echo    [!PRV_IDX!] [SKIP] !P_RAW! [Script protected]
    shift
    goto PREVIEW_LOOP
)
if not exist "!P_RAW!" (
    echo    [!PRV_IDX!] [ERR]  Not found: !P_RAW!
    shift
    goto PREVIEW_LOOP
)
call :CHECK_HIDDEN "!P_RAW!"
echo    [!PRV_IDX!] !STAT_TAG! !TYPE_TAG! !STAR_CHAR! !META_FULL!!TRAIL_SLASH!
shift
goto PREVIEW_LOOP

:PROCESS_LIST
:PROC_LOOP
if "%~1"=="" goto PROC_DONE
set "P_RAW=%~1"
shift
setlocal EnableDelayedExpansion
if "!P_RAW:~-1!"=="\" if not "!P_RAW:~-2!"==":\" set "P_RAW=!P_RAW:~0,-1!"
call :GET_PATH_META "!P_RAW!"
if "!P_RAW:~-2!"==":\" (
    echo   [SKIP] !P_RAW! [Drive root]
    shift
    goto PROC_LOOP
)
if /i "!MODE!"=="HIDE" if /i "!META_NAME!"=="!SCRIPT!" (
    echo   [SKIP] !META_FULL! [Script protected]
    shift
    goto PROC_LOOP
)
if not exist "!P_RAW!" (
    echo   [ERR] Not found: !P_RAW!
    set /a "FAIL_COUNT+=1"
    shift
    goto PROC_LOOP
)
call :CHECK_HIDDEN "!P_RAW!"
call :APPLY_SINGLE "!META_FULL!" "!ITEM_TYPE!" "!META_FULL!"
shift
goto PROC_LOOP
:PROC_DONE
endlocal & set "OK_COUNT=%OK_COUNT%" & set "FAIL_COUNT=%FAIL_COUNT%"
exit /b 0

:LIST_FROM_FILE
:: %1 = subroutine label called for each stashed argument line.
:: Runs with delayed expansion DISABLED while reading, so "!" in paths is
:: never corrupted; the quotes stored around each argument keep "&" and
:: spaces inside a single argument. The called subroutine re-enables
:: delayed expansion for its own work.
if not exist "%SH_ARGFILE%" exit /b 0
setlocal DisableDelayedExpansion
for /f "usebackq delims=" %%A in ("%SH_ARGFILE%") do call %1 %%A
endlocal
exit /b 0

:EXIT_APP
del "%SH_ARGFILE%" >nul 2>&1
cls
endlocal
exit /b 0
