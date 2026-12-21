@echo off
goto begin

  SPICETIFY EASY INSTALLER

  Installs Spicetify and its Marketplace, and can turn off Spotify's ads.
  Double-click this file to start it. It does not need admin rights.
  Made by Pops: https://github.com/LostMorality/SpicyEasy

  Credits
    adblockify by rxri, MIT License
      Copyright (c) 2021-2023 CharlieS1103, Copyright (c) 2024 ririxi
    SpotX by amd64fox and contributors, MIT License
      Copyright (c) 2021-2026 amd64fox
    Spicetify by the Spicetify team, LGPL-2.1
    Spicetify Marketplace by the Spicetify team, MIT License

  Parts of adblockify and SpotX are inside this file. Spicetify and the
  Marketplace are not: they are downloaded from their official pages.
  The full licence text is further down, in the part named credits.txt.
  Not made or approved by Spotify or by any of the projects above.

:begin
setlocal EnableExtensions DisableDelayedExpansion
title Spicetify Installer
set "SPX_VERSION=2.1.3"
set SPX_BUILD=213
set "SPX_UPDATE_URL=https://github.com/LostMorality/SpicyEasy/releases/latest/download/update.json"
set "SPX_SELF=%~f0"
set "SPX_DIR=%LOCALAPPDATA%\spicetify"
set "SPX_EXE=%LOCALAPPDATA%\spicetify\spicetify.exe"
set "SPX_CFG=%APPDATA%\spicetify"
set "SPX_HOME=%LOCALAPPDATA%\SpicetifyInstaller"
set "SPX_ENGINE=%LOCALAPPDATA%\SpicetifyInstaller\engine.ps1"
set "SPX_PS=%LOCALAPPDATA%\SpicetifyInstaller\app"
set "SPX_CACHE=%LOCALAPPDATA%\SpicetifyInstaller\cache"
set "SPOTIFY_DIR=%APPDATA%\Spotify"
set "SPOTIFY_EXE=%APPDATA%\Spotify\Spotify.exe"
set "UPD=%LOCALAPPDATA%\Spotify\Update"
set "PSEXE=%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe"
set "PSModulePath="
set "SPX_BYPASS="
set "SPX_SID="
set "SPX_BLOCKUPD="
set "SPX_DEFENDER="

for /f %%a in ('echo prompt $E^| cmd') do set "ESC=%%a"
set "G=%ESC%[92m"
set "R=%ESC%[91m"
set "Y=%ESC%[93m"
set "C=%ESC%[96m"
set "N=%ESC%[0m"

set "PATH=%SPX_DIR%;%PATH%"

if defined SPX_FORWARDED goto noForward
set "SPX_NEWER="
set "SPX_NEWBUILD=%SPX_BUILD%"
for %%F in ("%SPX_HOME%\installer\Spicetify_Installer-*.bat") do call :pickNewer "%%~fF" "%%~nF"
if not defined SPX_NEWER goto noForward
set "SPX_FORWARDED=1"
"%SPX_NEWER%" %*
exit /b
:noForward

set "SPX_FLAG=%TEMP%\SpicetifyInstaller.relaunch"
"%SystemRoot%\System32\whoami.exe" /groups | "%SystemRoot%\System32\findstr.exe" /c:"S-1-16-12288" >nul
if errorlevel 1 (
  del "%SPX_FLAG%" 2>nul
  goto start
)
if not exist "%SPX_FLAG%" goto relaunch
"%PSEXE%" -NoProfile -Command "if (((Get-Date) - (Get-Item -LiteralPath $env:SPX_FLAG).LastWriteTime).TotalSeconds -lt 120) { exit 0 } else { exit 1 }"
set "fresh=%errorlevel%"
del "%SPX_FLAG%" 2>nul
if "%fresh%"=="0" goto stillAdmin
:relaunch
echo Opening a new window for you...
type nul > "%SPX_FLAG%"
"%SystemRoot%\explorer.exe" "%~f0"
exit /b

:stillAdmin
call :prepare
cls
echo.
echo  %R%UH OH! This window is running as ADMIN.%N%
echo  Spicetify does not work in admin mode.
echo.
call :ps admininfo
echo.
echo   [Q]  Close this window
echo   [C]  Keep going anyway %Y%(not recommended)%N%
echo.
call :ask QC
if not "%pick%"=="C" goto quit
set "SPX_BYPASS=--bypass-admin"
goto menu

:start
call :prepare
if errorlevel 1 goto unpackFailed
if exist "%SPX_ENGINE%" start "" /b "%PSEXE%" -NoProfile -NonInteractive -ExecutionPolicy RemoteSigned -File "%SPX_ENGINE%" check <nul >nul 2>&1

:menu
call :status
call :versions
cls
echo.
echo  %C%==========================================================%N%
echo  %C%                 SPICETIFY  EASY INSTALLER  v%SPX_VERSION%%N%
echo  %C%==========================================================%N%
echo.
if defined SPX_BYPASS echo   %Y%Admin mode is ON. Things might not work right.%N%
if defined SPX_BYPASS echo.
if "%ST_SPOTIFY%"=="ok" if defined V_SPOTIFY     echo   Spotify        %G%%V_SPOTIFY%%N%
if "%ST_SPOTIFY%"=="ok" if not defined V_SPOTIFY echo   Spotify        %G%Found%N%
if "%ST_SPOTIFY%"=="store"   echo   Spotify        %R%Wrong kind - Microsoft Store version%N%
if "%ST_SPOTIFY%"=="missing" echo   Spotify        %R%Not found%N%
if not "%ST_SPX%"=="1" echo   Spicetify      %R%Not installed%N%
if "%ST_SPX%"=="1" if not defined V_SPX_NEW echo   Spicetify      %G%%V_SPX%%N%
if "%ST_SPX%"=="1" if defined V_SPX_NEW     echo   Spicetify      %G%%V_SPX%%N%   %Y%v%V_SPX_NEW% is out - updates by itself, or press U%N%
if not "%ST_MP%"=="1" echo   Marketplace    %R%Not installed%N%
if "%ST_MP%"=="1" if not defined V_MP_NEW echo   Marketplace    %G%%V_MP%%N%
if "%ST_MP%"=="1" if defined V_MP_NEW     echo   Marketplace    %G%%V_MP%%N%   %Y%v%V_MP_NEW% is out - updates by itself, or press U%N%
if defined V_THEME echo   Theme          %V_THEME%
if "%V_STATE%"=="on"  echo   Turned on      %G%Yes%N%
if "%V_STATE%"=="off" echo   Turned on      %R%No - Spotify looks normal right now%N%
if "%V_ADMODE%"=="off"      echo   Ad blocking    Off
if "%V_ADMODE%"=="standard" echo   Ad blocking    %G%Standard%N%
if "%V_ADMODE%"=="max"      echo   Ad blocking    %G%Max (SpotX + Adfree)%N%
if "%V_SPOTX%"=="foreign"   echo   SpotX          %Y%Found - added outside this installer%N%
if "%ST_UPD%"=="blocked" echo   Spotify updates %Y%Blocked%N%
if "%ST_SPX%"=="1" if defined V_STAGED echo   Ready          %G%%V_STAGED%%N% - installs next time Spotify opens
if "%ST_SPX%"=="1" if "%V_AUTOUPD%"=="0" echo   Auto updates   %Y%Off - press U%N%
echo.
if "%ST_SPOTIFY%"=="missing" goto recGet
if "%ST_SPOTIFY%"=="store" goto recStore
if not "%ST_SPX%%ST_MP%"=="11" goto recInstall
if "%V_STATE%"=="off" goto recOff
if "%V_ADMODE%"=="off" goto recAds
echo   %G%^>^> All set! Open Spotify and click Marketplace on the left.%N%
echo      Something wrong? Press 3.
goto recEnd
:recAds
echo   %G%^>^> All set!%N% Want ads gone too? Press 2.
goto recEnd
:recOff
echo   %Y%^>^> Spicetify is off. Press 3, then 1, to turn it back on.%N%
goto recEnd
:recGet
echo   %Y%^>^> Press S to get Spotify first.%N%
goto recEnd
:recStore
echo   %Y%^>^> Press S to swap to the normal Spotify first.%N%
goto recEnd
:recInstall
echo   %Y%^>^> Press 1 to install.%N%
:recEnd
echo.
echo  ----------------------------------------------------------
echo.
echo   [1]  Install Spicetify       %C%^<-- start here%N%
echo   [2]  Block ads
echo   [3]  Fix a problem
echo   [4]  Remove Spicetify
echo   [U]  Updates
echo   [S]  Install Spotify
echo   [D]  Downgrade Spotify     %Y%(optional)%N%
echo   [A]  About and credits
echo   [Q]  Close
echo.
call :ask 1234USDAQ
if "%pick%"=="1" goto install
if "%pick%"=="2" goto adMenu
if "%pick%"=="3" goto fixmenu
if "%pick%"=="4" goto uninstall
if "%pick%"=="U" goto updMenu
if "%pick%"=="S" goto getSpotify
if "%pick%"=="D" goto downgrade
if "%pick%"=="A" goto about
if "%pick%"=="Q" goto quit
goto menu

:install
call :requireSpotify
if errorlevel 2 goto getSpotify
if errorlevel 1 goto menu
cls
echo.
echo  %C%INSTALLING SPICETIFY...%N%
echo.
echo   - This takes about a minute.
echo   - Spotify will close and open again. That's normal.
echo   - %Y%Don't close this window.%N%
echo.
call :ps install
set "rc=%errorlevel%"
call :status
echo.
if not "%rc%"=="0" goto failed
if not "%ST_SPX%%ST_MP%"=="11" goto failed
call :engine prepare
call :shortcuts engine
if "%V_ADMODE%"=="off" goto installDone
echo  %C%Putting ad blocking back on...%N%
echo.
call :engine %V_ADMODE%
if errorlevel 1 goto failed
:installDone
echo  %G%==========================================================%N%
echo  %G%   ALL DONE!%N%
echo  %G%==========================================================%N%
echo.
echo   1. Open Spotify. It might already be open.
echo   2. Click %C%Marketplace%N% on the left side.
echo   3. Pick a theme you like!
if "%V_ADMODE%"=="off" echo   4. Want ads gone too? Come back and press %C%2%N%.
goto back

:adMenu
call :needSpx || goto back
call :requireSpotify
if errorlevel 2 goto getSpotify
if errorlevel 1 goto menu
cls
echo.
echo  %C%BLOCK ADS%N%
echo.
if "%V_ADMODE%"=="off"      echo   Right now: Off
if "%V_ADMODE%"=="standard" echo   Right now: %G%Standard%N%
if "%V_ADMODE%"=="max"      echo   Right now: %G%Max%N%
echo.
echo   [1]  Standard  %C%(simplest)%N%
echo        Adds the Adfree extension to Spicetify. It turns off Spotify's
echo        ad system while Spotify runs and keeps its ad list up to date.
echo        Spotify's program files are not changed.
echo.
echo   [2]  Max  %C%(strongest)%N%
echo        Also runs SpotX underneath Spicetify, so ads are blocked inside
echo        Spotify's program code too. Patches itself again after Spotify
echo        updates. %Y%The Spicetify and SpotX teams don't support using both.%N%
echo.
echo   [3]  Turn ad blocking off
echo   [B]  Go back
echo.
call :ask 123B
if "%pick%"=="1" goto adStandard
if "%pick%"=="2" goto adMax
if "%pick%"=="3" goto adOff
goto menu

:adStandard
cls
echo.
echo  %C%TURNING ON AD BLOCKING (STANDARD)...%N% Spotify will close and open again.
echo.
call :engine standard
if errorlevel 1 goto failed
call :shortcuts engine
echo.
echo  %G%DONE!%N% Ads are blocked.
echo.
echo   - Spotify's menu at the top right now has an %C%Adfree%N% entry with
echo     on/off switches.
echo   - Open Spotify from the %C%Spotify (Ad-free)%N% shortcut. After a Spotify
echo     update it turns ad blocking back on by itself.
echo   - Got Spotify pinned to your taskbar? Unpin it and pin %C%Spotify (Ad-free)%N%
echo     instead. The normal pin skips the update check.
echo   - If an ad still slips through, restart Spotify once.
goto back

:adMax
cls
echo.
echo  %C%MAX AD BLOCKING%N%
echo.
call :smartAppControl
if errorlevel 1 goto adMaxGo
echo  %Y%Max can't work on this PC.%N% Windows Smart App Control is on, and it
echo  won't open a Spotify that SpotX has changed. Nothing was changed.
echo.
echo  Use Standard instead. It leaves Spotify's program files alone, so it
echo  works with Smart App Control on.
echo.
choice /c YN /n /m "  Use Standard? Press Y for yes or N for no: "
if not "%errorlevel%"=="1" goto menu
goto adStandard
:adMaxGo
echo  SpotX gets downloaded fresh from its GitHub page every time it runs,
echo  so it is always the newest version.
echo.
echo  Stop Spotify from updating itself? Updates are the main thing that
echo  breaks Spicetify and SpotX. You can turn updates back on later.
echo.
choice /c YN /n /m "  Stop updates? Press Y for yes or N for no: "
if errorlevel 255 goto menu
if not errorlevel 1 goto menu
if errorlevel 2 (set "SPX_BLOCKUPD=0") else (set "SPX_BLOCKUPD=1")
echo.
echo  Windows Security can flag patched Spotify files. SpotX can add an
echo  exception for Spotify's folder. If you say yes, SpotX asks once more:
echo  type %C%y%N% and press Enter, then let Windows run it as admin.
echo.
choice /c YN /n /m "  Add the exception? Press Y for yes or N for no: "
if errorlevel 255 goto menu
if not errorlevel 1 goto menu
if errorlevel 2 (set "SPX_DEFENDER=0") else (set "SPX_DEFENDER=1")
echo.
echo  %C%Setting it up...%N% This takes a minute or two. %Y%Don't close this window.%N%
echo.
call :engine max
set "rc=%errorlevel%"
set "SPX_BLOCKUPD="
set "SPX_DEFENDER="
if not "%rc%"=="0" goto failed
call :shortcuts engine
echo.
echo  %G%DONE!%N% Ads are blocked by SpotX and Adfree.
echo.
echo   - Open Spotify from the new %C%Spotify (Ad-free)%N% shortcut on your
echo     desktop or Start menu. After a Spotify update it patches Spotify
echo     again before it opens, so that first start takes about a minute.
echo   - Got Spotify pinned to your taskbar? Unpin it and pin %C%Spotify (Ad-free)%N%
echo     instead. The normal pin skips the update check.
echo   - Something broke? Come back, press 2, then 1 to use Standard instead.
goto back

:smartAppControl
reg query "HKLM\SYSTEM\CurrentControlSet\Control\CI\Policy" /v VerifiedAndReputablePolicyState 2>nul | findstr /r /c:"0x1$" >nul
exit /b %errorlevel%

:adOff
cls
echo.
echo  %C%TURNING OFF AD BLOCKING...%N%
echo.
call :engine off
if errorlevel 1 goto failed
call :shortcuts engine
echo.
echo  %G%DONE!%N% Ad blocking is off. Your theme and extensions stay.
goto back

:fixmenu
set "AUTO_STATE=Off"
set "SPX_AUTOSTART=status"
call :psOut autostart AUTO_STATE
set "SPX_AUTOSTART="
cls
echo.
echo  %C%FIX A PROBLEM%N% - press the number for what is happening:
echo.
echo   [1]  Spotify looks normal again. My theme is gone.
echo   [2]  It says "spicetify is not recognized"
echo   [3]  It says "Cannot detect Spotify location"
echo   [4]  Spicetify turns off every time Spotify updates
echo   [5]  A theme or extension broke Spotify
echo   [6]  Stop Spotify from updating %Y%(only if an update broke it)%N%
echo   [7]  Let Spotify update again
echo   [8]  Open Spotify when my PC starts: %C%%AUTO_STATE%%N%
echo.
echo   [B]  Go back
echo.
call :ask 12345678B
if not defined pick goto menu
if "%pick%"=="B" goto menu
cls
echo.
goto fix%pick%

:fix1
call :needSpx || goto back
call :requireSpotify
if errorlevel 2 goto getSpotify
if errorlevel 1 goto menu
echo  %C%Turning Spicetify back on...%N% Spotify will close and open again.
echo.
if "%V_ADMODE%"=="off" goto fix1plain
call :engine %V_ADMODE%
if errorlevel 1 goto fail1
goto fixed1
:fix1plain
call :closeSpotify
"%SPX_EXE%" %SPX_BYPASS% backup apply
if not errorlevel 1 goto fixed1
echo.
echo  %C%Trying another way...%N%
echo.
"%SPX_EXE%" %SPX_BYPASS% restore backup apply
if errorlevel 1 goto fail1
:fixed1
echo.
echo  %G%FIXED!%N% Spicetify is back on.
goto back
:fail1
echo.
echo  %R%That didn't work.%N%
echo   - Go back and press %C%1%N% on the main menu to reinstall Spicetify.
echo   - If Spotify just updated, Spicetify might not support it yet.
echo     Wait a day or two, or use [6] to stop Spotify from updating.
goto failhelp

:fix2
call :needSpx || goto back
call :ps addpath
echo.
echo   %Y%Now close ALL black command windows and open a new one.%N%
echo   Still not working? Restart your PC.
goto back

:fix3
call :needSpx || goto back
if exist "%SPOTIFY_EXE%" goto fix3set
echo  %R%Spotify isn't installed the normal way.%N%
echo  Go back and press %C%S%N% to get the right Spotify.
goto back
:fix3set
if not exist "%SPOTIFY_DIR%\prefs" goto fix3noprefs
"%SPX_EXE%" %SPX_BYPASS% config spotify_path "%SPOTIFY_DIR%" prefs_path "%SPOTIFY_DIR%\prefs"
if errorlevel 1 goto failed
echo.
echo  %G%Found it!%N% Now turning Spicetify on...
echo.
goto fix1
:fix3noprefs
echo  %Y%Spotify needs to be opened once first.%N%
echo.
echo   1. Open Spotify and log in.
echo   2. Close Spotify. Also right-click its icon by the clock and pick Quit.
echo   3. Come back here and try [3] again.
goto back

:fix4
call :needSpx || goto back
echo  %C%Making the Spotify (Ad-free) shortcut...%N%
echo.
del "%SPX_HOME%\shortcuts.txt" 2>nul
call :shortcuts engine
echo.
echo  %G%DONE!%N% Open Spotify from the %C%Spotify (Ad-free)%N% shortcut on your
echo  desktop or Start menu. It turns Spicetify back on after Spotify updates.
echo  A small window shows in the taskbar for a moment. That is normal.
goto back

:fix5
call :needSpx || goto back
echo  %C%Opening Spotify's repair tools...%N%
echo.
"%SPX_EXE%" %SPX_BYPASS% enable-devtools
echo.
echo  When Spotify opens again:
echo.
echo   1. Right-click an empty spot and pick %C%Inspect%N%.
echo   2. Click the %C%Console%N% tab at the top.
echo   3. Type this at the bottom and press Enter:
echo.
echo          %G%Marketplace.reset^(^)%N%
echo.
echo      If nothing happens, type  %G%allow pasting%N%  and press Enter first.
echo   4. Close Spotify. Also right-click its icon by the clock and pick Quit.
echo   5. Open Spotify again. It's fixed!
goto back

:fix6
echo  This stops Spotify from updating, so a new update can't break Spicetify.
echo  %Y%Remember to come back and use [7] later%N% so Spotify can update again.
echo.
choice /c YN /n /m "  Stop Spotify updates? Press Y for yes or N for no: "
if not "%errorlevel%"=="1" goto fixmenu
echo.
call :blockUpdates
if errorlevel 1 goto failed
if not "%V_ADMODE%"=="max" goto fix6done
echo  %C%Telling SpotX to block updates too...%N%
echo.
set "SPX_BLOCKUPD=1"
call :engine max
set "rc=%errorlevel%"
set "SPX_BLOCKUPD="
if not "%rc%"=="0" goto failed
:fix6done
echo  %G%DONE!%N% Spotify won't update anymore.
goto back

:fix7
call :closeSpotify
if exist "%UPD%" call :removeUpd
if exist "%UPD%" goto failed
if exist "%SPX_EXE%" "%SPX_EXE%" %SPX_BYPASS% spotify-updates unblock >nul 2>&1
if not "%V_ADMODE%"=="max" goto fix7done
echo  %C%Telling SpotX to allow updates too...%N%
echo.
set "SPX_BLOCKUPD=0"
call :engine max -NoStart
set "rc=%errorlevel%"
set "SPX_BLOCKUPD="
if not "%rc%"=="0" goto failed
:fix7done
echo  %G%DONE!%N% Spotify can update again.
echo.
echo   1. Open Spotify and let it update.
if "%V_ADMODE%"=="max" echo   2. Close it and open it again from Spotify (Ad-free). It patches itself.
if not "%V_ADMODE%"=="max" echo   2. Then come back, press 3, then 1, to turn Spicetify back on.
goto back

:fix8
set "SPX_AUTOSTART=on"
if "%AUTO_STATE%"=="On" set "SPX_AUTOSTART=off"
echo  Spotify restarts for a moment so it can save this.
echo.
call :ps autostart
set "rc=%errorlevel%"
set "SPX_AUTOSTART="
if not "%rc%"=="0" goto back
echo.
echo  %G%DONE!%N% Press [8] again any time to switch it back.
if "%AUTO_STATE%"=="On" goto back
echo.
echo  If Spotify updates itself, it can open without ad blocking until you
echo  open Spotify (Ad-free) once. It then fixes itself. Press [6] to stop
echo  Spotify updates if you never want that to happen.
goto back

:uninstall
cls
echo.
echo  %C%REMOVE SPICETIFY%N%
echo.
echo  This puts Spotify back to normal and deletes Spicetify,
echo  your themes, extensions, Marketplace and the ad blocking.
echo.
choice /c YN /n /m "  Remove it? Press Y for yes or N for no: "
if not "%errorlevel%"=="1" goto menu
echo.
if "%V_ADMODE%"=="off" goto unPlain
if not exist "%SPX_ENGINE%" goto unPlain
call :engine off -NoStart
if errorlevel 1 goto failed
:unPlain
set "SPX_KEEP=%TEMP%\SpicetifyInstaller.xpui.bak.keep"
if exist "%SPOTIFY_DIR%\Apps\xpui.bak" copy /y "%SPOTIFY_DIR%\Apps\xpui.bak" "%SPX_KEEP%" >nul
if exist "%SPX_EXE%" "%SPX_EXE%" %SPX_BYPASS% -n restore
if exist "%SPX_KEEP%" if not exist "%SPOTIFY_DIR%\Apps\xpui.bak" copy /y "%SPX_KEEP%" "%SPOTIFY_DIR%\Apps\xpui.bak" >nul
call :closeSpotify
del "%SPX_KEEP%" 2>nul
call :shortcuts off >nul
call :ps removepath
if exist "%SPX_CFG%" rmdir /s /q "%SPX_CFG%"
if exist "%SPX_DIR%" rmdir /s /q "%SPX_DIR%"
if exist "%SPX_HOME%" rmdir /s /q "%SPX_HOME%"
echo.
if exist "%SPX_DIR%" goto failed
if exist "%SPX_CFG%" goto failed
echo  %G%DONE!%N% Spicetify is gone.
echo  If Spotify still looks different, reinstall Spotify with %C%S%N%.
echo.
echo  ----------------------------------------------------------
echo  Press any key to close.
pause >nul
goto quit

:updMenu
call :needSpx || goto back
cls
echo.
echo  %C%UPDATES%N%
echo.
if "%V_AUTOUPD%"=="0" (echo   Automatic updates   %Y%Off%N%) else (echo   Automatic updates   %G%On%N%)
if defined V_LASTCHECK echo   Last checked        %V_LASTCHECK%
if not defined V_LASTCHECK echo   Last checked        Not yet
if defined V_STAGED echo   Ready to install    %G%%V_STAGED%%N%
if defined V_STAGED echo                       installs the next time Spotify opens
if defined V_SPOTXAV echo   SpotX               %Y%Blocked by your antivirus, so it stays as it is%N%
echo.
echo   You don't need to open this installer for updates. Open Spotify with
echo   %C%Spotify ^(Ad-free^)%N%. It checks for updates every time and puts them in
echo   before Spotify opens:
echo    - Spicetify and Marketplace. The old version comes back if a new one
echo      breaks.
echo    - When Spotify updates itself, your theme and ad blocking are set up
echo      again straight away.
echo    - Adfree refreshes its list of ad switches inside Spotify every 12 hours.
echo    - SpotX ^(Max only^).
if defined SPX_UPDATE_URL echo    - This installer and Adfree itself, from its own GitHub page.
echo.
echo   [1]  Check and update now %C%^(Spotify closes if there is something to install^)%N%
if "%V_AUTOUPD%"=="0" (echo   [2]  Turn automatic updates on) else (echo   [2]  Turn automatic updates off)
echo   [B]  Go back
echo.
call :ask 12B
if "%pick%"=="1" goto updNow
if "%pick%"=="2" goto updToggle
goto menu

:updNow
cls
echo.
echo  %C%CHECKING FOR UPDATES...%N%
echo.
call :engine update
if errorlevel 1 goto failed
echo.
echo  %G%DONE!%N%
goto back

:updToggle
if "%V_AUTOUPD%"=="0" (call :engine autoupdate -Value on) else (call :engine autoupdate -Value off)
if errorlevel 1 goto failed
if exist "%SPX_CACHE%\latest.cmd" call "%SPX_CACHE%\latest.cmd"
goto updMenu

:about
cls
echo.
echo  %C%ABOUT THIS INSTALLER%N%   v%SPX_VERSION%, build %SPX_BUILD%
echo.
echo  %C%Is this file the real one?%N%
echo   This code should match the one posted for this version at
echo   %C%github.com/LostMorality/SpicyEasy/releases%N%
echo   If it is different, don't use this file.
call :ps about
echo.
echo  %C%Windows or my antivirus shows a warning%N%
echo   Windows warns about most files that few people have downloaded. An
echo   antivirus can also dislike changed Spotify files. Only keep going if
echo   you trust where you got it. Never turn your antivirus off for it.
echo.
echo  %C%Where things go%N%
echo   Spicetify      %%LOCALAPPDATA%%\spicetify
echo   Your themes    %%APPDATA%%\spicetify
echo   This helper    %%LOCALAPPDATA%%\SpicetifyInstaller
echo.
echo  %C%Thank you to%N%
echo   Made by Pops. Built with help from:
echo   adblockify by rxri ^(MIT^)       SpotX by amd64fox ^(MIT^)
echo   Spicetify ^(LGPL-2.1^)           Spicetify Marketplace ^(MIT^)
echo   Not made or approved by Spotify or by these projects.
echo.
echo   [L]  Read the full credits and licences
echo   [B]  Go back
echo.
call :ask LB
if not "%pick%"=="L" goto menu
if not exist "%SPX_PS%\credits.txt" call :unpack
if exist "%SPX_PS%\credits.txt" start "" "%SystemRoot%\System32\notepad.exe" "%SPX_PS%\credits.txt"
goto about

:getSpotify
call :status
cls
echo.
echo  %C%INSTALLING SPOTIFY...%N%
echo.
echo   - This takes a minute or two.
if "%ST_SPOTIFY%"=="store" echo   - The Microsoft Store version gets removed first.
echo   - Spotify will open by itself when it's done.
echo   - %Y%Don't close this window.%N%
echo.
call :closeSpotify
call :ps getspotify
set "rc=%errorlevel%"
call :status
if not "%rc%"=="0" goto getManual
if not "%ST_SPOTIFY%"=="ok" goto getManual
echo.
echo  %G%DONE!%N% Spotify is installed.
echo.
echo   1. Log in to Spotify in the window that opened.
echo   2. Come back here and press %C%1%N%.
goto back

:getManual
echo.
echo  %Y%That didn't work, so let's do it by hand.%N%
echo.
if not "%ST_SPOTIFY%"=="store" goto getDownload
echo  You have the Microsoft Store version. It needs to go first.
echo.
echo   1. A Settings window will open.
echo   2. Find %C%Spotify%N% in the list, click the %C%...%N% next to it, then %C%Uninstall%N%.
echo.
pause
start "" "ms-settings:appsfeatures"
echo.
:getDownload
echo   1. Your web browser will open the Spotify download page.
echo   2. Download Spotify and install it.
echo   3. Open Spotify and log in.
echo   4. Come back here and press %C%1%N%.
echo.
pause
start "" "https://www.spotify.com/download/windows/"
goto menu

:downgrade
call :requireSpotify
if errorlevel 2 goto getSpotify
if errorlevel 1 goto menu
cls
echo.
echo  %C%DOWNGRADE SPOTIFY%N% - go back to an older Spotify version.
echo  Use this when a Spotify update broke Spicetify.
echo.
call :ps downgrade
set "rc=%errorlevel%"
if "%rc%"=="3" goto menu
if not "%rc%"=="0" goto failed
call :status
if "%ST_UPD%"=="blocked" goto dgApply
echo.
echo  Spotify will update itself again next time it opens,
echo  unless updates are stopped.
echo.
choice /c YN /n /m "  Stop Spotify updates? Press Y for yes or N for no: "
if not "%errorlevel%"=="1" goto dgApply
call :blockUpdates
if errorlevel 1 goto failed
set "SPX_BLOCKUPD=1"
echo.
echo  %G%Spotify won't update anymore.%N% Use [3] then [7] later to undo this.
:dgApply
if not exist "%SPX_EXE%" goto dgDone
echo.
echo  %C%Turning Spicetify back on...%N% Spotify will close and open again.
echo.
if "%V_ADMODE%"=="off" goto dgPlain
call :engine %V_ADMODE%
set "rc=%errorlevel%"
set "SPX_BLOCKUPD="
if not "%rc%"=="0" goto failed
goto dgDone
:dgPlain
set "SPX_BLOCKUPD="
"%SPX_EXE%" %SPX_BYPASS% backup apply
if errorlevel 1 goto failed
:dgDone
echo.
echo  %G%DONE!%N% Open Spotify and check it out.
goto back

:psOut
set "%~2="
if not exist "%SPX_PS%\%~1.ps1" call :unpack
for /f "usebackq delims=" %%a in (`""%PSEXE%" -NoProfile -ExecutionPolicy RemoteSigned -File "%SPX_PS%\%~1.ps1""`) do set "%~2=%%a"
exit /b 0
:unpackFailed
echo.
echo  %R%This installer couldn't unpack its helper scripts.%N%
echo  Make sure PowerShell isn't blocked on this PC, then try again.
echo.
pause
goto quit

:failed
echo  %R%==========================================================%N%
echo  %R%   SOMETHING WENT WRONG%N%
echo  %R%==========================================================%N%
echo.
echo   - Scroll up and look for red text. That's the problem.
echo   - Close Spotify all the way and try again.
:failhelp
echo   - Still stuck? Take a screenshot of this window and ask for help at
echo     %C%github.com/LostMorality/SpicyEasy/issues%N%
:back
del "%SPX_CACHE%\status.cmd" 2>nul
echo.
echo  ----------------------------------------------------------
echo  Press any key to go back to the menu.
pause >nul
goto menu

:ask
set "pick="
set "keys=_%~1"
choice /c %~1 /n /m "  Press a key: "
set "keynum=%errorlevel%"
if %keynum% LSS 1 exit /b 0
if %keynum% GTR 9 exit /b 0
call set "pick=%%keys:~%keynum%,1%%"
exit /b 0

:status
set "ST_SPOTIFY=ok"
set "ST_SPX=0"
set "ST_MP=0"
set "ST_UPD=allowed"
if exist "%SPX_EXE%" set "ST_SPX=1"
if exist "%SPX_CFG%\CustomApps\marketplace\" set "ST_MP=1"
icacls "%UPD%" 2>nul | "%SystemRoot%\System32\findstr.exe" /c:"(DENY)" >nul && set "ST_UPD=blocked"
if exist "%SPOTIFY_EXE%" exit /b 0
set "ST_SPOTIFY=missing"
if exist "%LOCALAPPDATA%\Packages\SpotifyAB.SpotifyMusic_zpdnekdrzrea0\" set "ST_SPOTIFY=store"
exit /b 0

:versions
if not exist "%SPX_CACHE%\" mkdir "%SPX_CACHE%" 2>nul
if exist "%SPX_CACHE%\latest.cmd" call "%SPX_CACHE%\latest.cmd"
set "SPX_KEY=%SPX_BUILD%.%SPX_BYPASS%"
for %%F in ("%SPOTIFY_EXE%" "%SPX_EXE%" "%SPX_CFG%\CustomApps\marketplace\extension.js" "%SPX_CFG%\config-xpui.ini" "%SPX_HOME%\state.json" "%SPOTIFY_DIR%\Spotify.dll.bak" "%SPOTIFY_DIR%\Apps\xpui.spa" "%SPX_CACHE%\latest.cmd") do call set "SPX_KEY=%%SPX_KEY%%.%%~zF.%%~tF"
if exist "%SPOTIFY_DIR%\Apps\xpui\" set "SPX_KEY=%SPX_KEY%.on"
set "V_KEY="
if exist "%SPX_CACHE%\status.cmd" call "%SPX_CACHE%\status.cmd"
if "%V_KEY%"=="%SPX_KEY%" goto versionsDone
call :ps versions > "%SPX_CACHE%\status.tmp" 2>nul
move /y "%SPX_CACHE%\status.tmp" "%SPX_CACHE%\status.cmd" >nul 2>&1
if exist "%SPX_CACHE%\status.cmd" call "%SPX_CACHE%\status.cmd"
:versionsDone
if not defined V_ADMODE set "V_ADMODE=off"
exit /b 0

:needSpx
if exist "%SPX_EXE%" exit /b 0
echo.
echo  %Y%Spicetify isn't installed yet.%N%
echo  Go back and press %C%1%N% on the main menu first.
exit /b 1

:requireSpotify
call :status
if "%ST_SPOTIFY%"=="ok" exit /b 0
cls
echo.
if "%ST_SPOTIFY%"=="store" goto reqStore
echo  %R%Spotify isn't installed.%N%
echo  Spicetify needs the normal Spotify from the Spotify website.
echo.
echo   [S]  Get Spotify
echo   [B]  Go back
echo.
call :ask SB
if "%pick%"=="S" exit /b 2
exit /b 1
:reqStore
echo  %R%You have the Microsoft Store version of Spotify.%N%
echo  Spicetify doesn't work well with it.
echo.
echo   [S]  Swap to the normal Spotify %C%(best)%N%
echo   [C]  Try anyway
echo   [B]  Go back
echo.
call :ask SCB
if "%pick%"=="S" exit /b 2
if "%pick%"=="C" exit /b 0
exit /b 1

:closeSpotify
taskkill /im Spotify.exe >nul 2>&1
for /l %%i in (1,1,6) do (
  tasklist /fi "imagename eq Spotify.exe" /nh 2>nul | find /i "Spotify.exe" >nul || goto closeSpotifyDone
  ping -n 2 127.0.0.1 >nul
)
for /l %%i in (1,1,15) do (
  tasklist /fi "imagename eq Spotify.exe" /nh 2>nul | find /i "Spotify.exe" >nul || goto closeSpotifyDone
  taskkill /f /im Spotify.exe >nul 2>&1
  ping -n 2 127.0.0.1 >nul
)
:closeSpotifyDone
ping -n 2 127.0.0.1 >nul
exit /b 0

:userSid
if defined SPX_SID exit /b 0
for /f "tokens=2 delims=," %%s in ('"%SystemRoot%\System32\whoami.exe" /user /fo csv /nh') do set "SPX_SID=%%~s"
if defined SPX_SID exit /b 0
exit /b 1

:blockUpdates
call :closeSpotify
call :userSid || exit /b 1
if exist "%UPD%" call :removeUpd
mkdir "%UPD%" 2>nul
if not exist "%UPD%\" exit /b 1
icacls "%UPD%" /deny "*%SPX_SID%:D" >nul || exit /b 1
icacls "%UPD%" /deny "*%SPX_SID%:R" >nul || exit /b 1
exit /b 0

:removeUpd
call :userSid
if defined SPX_SID icacls "%UPD%" /remove:d "*%SPX_SID%" >nul 2>&1
icacls "%UPD%" /remove:d "%USERNAME%" >nul 2>&1
rmdir /s /q "%UPD%" 2>nul
if exist "%UPD%" del /f /q "%UPD%" 2>nul
exit /b 0

:shortcuts
set "SPX_TARGET=%~1"
set "SPX_LINKS="
if exist "%SPX_HOME%\shortcuts.txt" set /p SPX_LINKS=<"%SPX_HOME%\shortcuts.txt"
if "%SPX_TARGET%"=="engine" if "%SPX_LINKS%"=="adfree" exit /b 0
call :installEngine >nul 2>&1
call :ps shortcuts
exit /b %errorlevel%

:installEngine
set "SPX_HAVEBUILD=0"
if exist "%SPX_HOME%\build.txt" set /p SPX_HAVEBUILD=<"%SPX_HOME%\build.txt"
for /f "delims=0123456789" %%x in ("%SPX_HAVEBUILD%") do set "SPX_HAVEBUILD=0"
if %SPX_HAVEBUILD% GTR %SPX_BUILD% if exist "%SPX_ENGINE%" exit /b 0
if not exist "%SPX_PS%\engine.ps1" call :unpack
mkdir "%SPX_HOME%" 2>nul
copy /y "%SPX_PS%\engine.ps1" "%SPX_HOME%\" >nul || exit /b 1
copy /y "%SPX_PS%\adfree.js" "%SPX_HOME%\" >nul || exit /b 1
copy /y "%SPX_PS%\adfree-patch.ini" "%SPX_HOME%\" >nul || exit /b 1
if exist "%SPX_PS%\update-key.xml" copy /y "%SPX_PS%\update-key.xml" "%SPX_HOME%\" >nul
>"%SPX_HOME%\build.txt" echo %SPX_BUILD%
exit /b 0

:engine
call :installEngine
if errorlevel 1 (
  echo  %R%Couldn't copy the ad blocking files to %SPX_HOME%.%N%
  exit /b 1
)
"%PSEXE%" -NoProfile -ExecutionPolicy RemoteSigned -File "%SPX_ENGINE%" %*
exit /b %errorlevel%

:quit
exit /b 0

:pickNewer
set "nb=%~2"
set "nb=%nb:*-=%"
if not defined nb exit /b 0
for /f "delims=0123456789" %%x in ("%nb%") do exit /b 0
if %nb% LEQ %SPX_NEWBUILD% exit /b 0
set "SPX_NEWBUILD=%nb%"
set "SPX_NEWER=%~1"
exit /b 0

:prepare
for %%A in ("%SPX_SELF%") do set "SPX_STAMP=%SPX_BUILD% %%~zA %%~tA"
set "SPX_OLDSTAMP="
if exist "%SPX_PS%\stamp.txt" set /p SPX_OLDSTAMP=<"%SPX_PS%\stamp.txt"
if "%SPX_OLDSTAMP%"=="%SPX_STAMP%" if exist "%SPX_PS%\versions.ps1" exit /b 0
call :unpack || exit /b 1
>"%SPX_PS%\stamp.txt" echo %SPX_STAMP%
del "%SPX_CACHE%\status.cmd" 2>nul
if exist "%TEMP%\SpicetifyInstaller\" rmdir /s /q "%TEMP%\SpicetifyInstaller" 2>nul
if exist "%SPX_ENGINE%" call :installEngine >nul 2>&1
exit /b 0

:ps
if not exist "%SPX_PS%\%~1.ps1" call :unpack
if not exist "%SPX_PS%\%~1.ps1" exit /b 1
"%PSEXE%" -NoProfile -ExecutionPolicy RemoteSigned -File "%SPX_PS%\%~1.ps1"
exit /b %errorlevel%

:unpack
if not exist "%SPX_PS%\" mkdir "%SPX_PS%" 2>nul
"%PSEXE%" -NoProfile -ExecutionPolicy RemoteSigned -Command "$ErrorActionPreference='Stop'; $o=$null; foreach ($l in [IO.File]::ReadAllLines($env:SPX_SELF)) { if (-not $o -and $l -match '^#(PS|FILE):([\w.\-]+)$') { $bom = $matches[1] -eq 'PS'; $name = $matches[2]; if ($bom) { $name += '.ps1' }; $o = Join-Path $env:SPX_PS $name; $b = New-Object Text.StringBuilder } elseif ($o -and $l -eq '#END') { [IO.File]::WriteAllText($o, $b.ToString(), (New-Object Text.UTF8Encoding $bom)); $o = $null } elseif ($o) { [void]$b.Append($l).Append([char]13).Append([char]10) } }"
if errorlevel 1 exit /b 1
if not exist "%SPX_PS%\versions.ps1" exit /b 1
exit /b 0

#PS:admininfo
$lua = (Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System' -ErrorAction SilentlyContinue).EnableLUA
$sid = [Security.Principal.WindowsIdentity]::GetCurrent().User.Value
if ($lua -eq 0) {
  Write-Host ' WHY: A Windows safety setting called UAC is turned off.' -ForegroundColor Yellow
  Write-Host ''
  Write-Host ' HOW TO FIX IT:'
  Write-Host '   1. Press the Windows key and type  UAC'
  Write-Host '   2. Open "Change User Account Control settings".'
  Write-Host '   3. Move the slider to the 2nd notch from the top.'
  Write-Host '   4. Click OK, then RESTART your PC.'
  Write-Host '   5. Open this file again.'
} elseif ($sid -like '*-500') {
  Write-Host ' WHY: You are signed in to the special built-in "Administrator" account.' -ForegroundColor Yellow
  Write-Host ''
  Write-Host ' HOW TO FIX IT:'
  Write-Host '   Make a normal account: Settings, Accounts, Other users, Add account.'
  Write-Host '   Sign in to that account and open this file again.'
  Write-Host '   Or press C below to keep going anyway.'
} else {
  Write-Host ' HOW TO FIX IT:'
  Write-Host '   Close this window and double-click the file again.'
  Write-Host '   Do NOT right-click it and pick "Run as administrator".'
}
#END

#PS:about
try {
  $sha = [Security.Cryptography.SHA256]::Create()
  $file = [IO.File]::Open($env:SPX_SELF, 'Open', 'Read', 'ReadWrite')
  try { $code = [BitConverter]::ToString($sha.ComputeHash($file)).Replace('-', '').ToLower() } finally { $file.Dispose(); $sha.Dispose() }
  Write-Host "  $code" -ForegroundColor Green
} catch {
  Write-Host '  The code could not be read.' -ForegroundColor Yellow
}
#END

#PS:getspotify
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
$spotifyExe = Join-Path $env:APPDATA 'Spotify\Spotify.exe'
$setup = Join-Path $env:TEMP ('SpotifySetup-' + [guid]::NewGuid().ToString('N') + '.exe')
$rc = 1
try {
  $store = Get-AppxPackage -Name 'SpotifyAB.SpotifyMusic' -ErrorAction SilentlyContinue
  if ($store) {
    Write-Host ' Removing the Microsoft Store version...' -ForegroundColor Cyan
    $store | Remove-AppxPackage
  }
  Write-Host ' Downloading Spotify...' -ForegroundColor Cyan
  Invoke-WebRequest -UseBasicParsing -Uri 'https://download.scdn.co/SpotifySetup.exe' -OutFile $setup
  $sig = Get-AuthenticodeSignature -LiteralPath $setup
  if ($sig.Status -ne 'Valid' -or $sig.SignerCertificate.Subject -notmatch '(^|, )O=Spotify AB(,|$)') {
    throw 'The download is not signed by Spotify, so it was not used.'
  }
  Write-Host ' Installing Spotify...' -ForegroundColor Cyan
  $before = if (Test-Path $spotifyExe) { (Get-Item -LiteralPath $spotifyExe).LastWriteTimeUtc } else { $null }
  $run = Start-Process -FilePath $setup -PassThru
  $null = $run.Handle
  $run.WaitForExit()
  for ($i = 0; $i -lt 60 -and -not (Test-Path $spotifyExe); $i++) { Start-Sleep -Seconds 2 }
  if (Test-Path $spotifyExe) {
    if ($run.ExitCode -ne 0 -and (Get-Item -LiteralPath $spotifyExe).LastWriteTimeUtc -eq $before) {
      throw "Spotify's own installer stopped with code $($run.ExitCode), so nothing was changed."
    }
    $dir = Split-Path $spotifyExe
    foreach ($n in 'Spotify.bak', 'Spotify.dll.bak', 'chrome_elf.dll.bak', 'Apps\xpui.bak', 'Apps\xpui') {
      $f = Join-Path $dir $n
      if (Test-Path -LiteralPath $f) { Remove-Item -LiteralPath $f -Recurse -Force -ErrorAction SilentlyContinue }
    }
    $rc = 0
  }
} catch {
  Write-Host (' ERROR: ' + $_.Exception.Message) -ForegroundColor Red
}
Remove-Item -LiteralPath $setup -Force -ErrorAction SilentlyContinue
exit $rc
#END

#PS:downgrade
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
$spotifyDir = Join-Path $env:APPDATA 'Spotify'
$spotifyExe = Join-Path $spotifyDir 'Spotify.exe'
$cfgDir = Join-Path $env:APPDATA 'spicetify'
$ini = Join-Path $cfgDir 'config-xpui.ini'
$arch = 'x64'
if ($env:PROCESSOR_ARCHITECTURE -eq 'ARM64' -or $env:PROCESSOR_ARCHITEW6432 -eq 'ARM64') { $arch = 'arm64' }
function Test-SignedBySpotify($file) {
  $s = Get-AuthenticodeSignature -LiteralPath $file
  $s.Status -eq 'Valid' -and $s.SignerCertificate.Subject -match '(^|, )O=Spotify AB(,|$)'
}
function Short($v) { ($v -split '\.')[0..3] -join '.' }
function Nice($date) { try { [datetime]::ParseExact($date, 'dd.MM.yyyy', $null).ToString('MMM d, yyyy') } catch { '' } }
function ReadKey { ([string][Console]::ReadKey($true).KeyChar).ToUpper() }

$have = ''
if (Test-Path $spotifyExe) { $have = Short ([Diagnostics.FileVersionInfo]::GetVersionInfo($spotifyExe).FileVersion) }
$worked = ''
if (Test-Path $ini) {
  $m = [regex]::Match([IO.File]::ReadAllText($ini), '(?ms)^\[Backup\].*?^\s*version\s*=\s*(\d+(\.\d+){3})')
  if ($m.Success) { $worked = $m.Groups[1].Value }
}

Write-Host ' Getting the list of Spotify versions...'
try {
  $table = Invoke-RestMethod -UseBasicParsing -TimeoutSec 30 -Uri 'https://raw.githubusercontent.com/LoaderSpot/table/main/table/versions.json'
} catch {
  Write-Host (' ERROR: Could not get the list. ' + $_.Exception.Message) -ForegroundColor Red
  exit 1
}
$all = @(@(foreach ($p in $table.PSObject.Properties) {
  $w = $p.Value.win.$arch
  if ($w.url -and $p.Name -match '^\d+(\.\d+){3}$') {
    [pscustomobject]@{ Version = $p.Name; Full = $p.Value.fullversion; Url = $w.url; Size = [long]$w.size; Date = $w.date }
  }
}) | Sort-Object { [version]$_.Version } -Descending)

$picks = New-Object System.Collections.ArrayList
$seen = @{}
foreach ($e in $all) {
  $release = ($e.Version -split '\.')[0..2] -join '.'
  if ($seen[$release]) { continue }
  $seen[$release] = 1
  [void]$picks.Add($e)
  if ($picks.Count -ge 8) { break }
}
$w = $all | Where-Object { $_.Version -eq $worked } | Select-Object -First 1
if ($w -and -not ($picks | Where-Object { $_.Version -eq $worked })) {
  if ($picks.Count -ge 8) { $picks[7] = $w } else { [void]$picks.Add($w) }
}

Write-Host ''
if ($have) { Write-Host " You have Spotify v$have. Pick the version you want:" } else { Write-Host ' Pick the version you want:' }
Write-Host ''
for ($i = 0; $i -lt $picks.Count; $i++) {
  $e = $picks[$i]
  Write-Host ('   [{0}]  {1,-14} {2,-13}' -f ($i + 1), $e.Version, (Nice $e.Date)) -NoNewline
  if ($e.Version -eq $have) { Write-Host 'you have this' -ForegroundColor Green }
  elseif ($e.Version -eq $worked) { Write-Host 'Spicetify worked with this one' -ForegroundColor Green }
  else { Write-Host '' }
}
Write-Host '   [T]  Type a version number'
Write-Host '   [B]  Go back'
Write-Host ''
$pick = $null
while (-not $pick) {
  $k = ReadKey
  if ($k -eq 'B') { exit 3 }
  if ($k -match '^[1-9]$' -and [int]$k -le $picks.Count) { $pick = $picks[[int]$k - 1] }
  elseif ($k -eq 'T') {
    $v = (Read-Host ' Version, like 1.2.93 or 1.2.93.667').Trim()
    $pick = $all | Where-Object { $v -and ($_.Version -eq $v -or $_.Version.StartsWith("$v.")) } | Select-Object -First 1
    if (-not $pick) { Write-Host " Can't find Spotify $v for Windows. Pick from the list or try another number." -ForegroundColor Yellow }
  }
}

Write-Host ''
Write-Host " Spotify v$($pick.Version) will replace the Spotify you have now."
Write-Host (' Your login and settings stay. Download size: about {0} MB.' -f [math]::Round($pick.Size / 1MB))
Write-Host ''
Write-Host '   [Y]  Yes, install it'
Write-Host '   [N]  No, go back'
Write-Host ''
do { $k = ReadKey } until ($k -eq 'Y' -or $k -eq 'N')
if ($k -eq 'N') { exit 3 }

$tmp = Join-Path $env:TEMP ('spx-spotify-' + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $tmp | Out-Null
$rc = 1
$installing = $false
try {
  $setup = Join-Path $tmp 'SpotifySetup.exe'
  Write-Host ''
  $cache = Join-Path $env:TEMP 'spx-spotify-downloads'
  New-Item -ItemType Directory -Path $cache -Force | Out-Null
  Get-ChildItem -LiteralPath $cache -Filter '*.part' | Where-Object { $_.LastWriteTime -lt (Get-Date).AddDays(-7) } | Remove-Item -Force
  $part = Join-Path $cache ([IO.Path]::GetFileName(([Uri]$pick.Url).AbsolutePath) + '.part')
  $total = [long]$pick.Size
  $buf = New-Object byte[] 65536
  function Show($note) {
    $line = ' Downloading... '
    if ($total) { $line += '{0,3}% ({1} of {2} MB)' -f [math]::Floor(100 * $done / $total), [math]::Floor($done / 1MB), [math]::Round($total / 1MB) }
    if ($note) { $line += "  $note" }
    Write-Host ("`r" + $line.PadRight(78)) -NoNewline -ForegroundColor Cyan
  }
  $file = [IO.File]::Open($part, 'OpenOrCreate', 'Write')
  try {
    $done = $file.Length
    if ($total -and $done -gt $total) { $file.SetLength(0); $done = 0L }
    [void]$file.Seek($done, 'Begin')
    if ($done) { Show 'picking up where it stopped' }
    $lastProgress = Get-Date
    while ($total -eq 0 -or $done -lt $total) {
      $resp = $null
      $wait = 5
      $before = $done
      $writeErr = $null
      $file.SetLength($done)
      $file.Position = $done
      try {
        $req = [Net.HttpWebRequest]::Create($pick.Url)
        $req.AddRange($done)
        $req.Timeout = 30000
        $req.ReadWriteTimeout = 30000
        $resp = $req.GetResponse()
        $range = [string]$resp.Headers['Content-Range']
        if ([int]$resp.StatusCode -ne 206 -or $range -notmatch "^bytes $done-\d+/(\d+)$") { throw 'junk reply' }
        if ($total -and [long]$matches[1] -ne $total) { throw 'wrong file' }
        $total = [long]$matches[1]
        $in = $resp.GetResponseStream()
        $shown = Get-Date
        while (($n = $in.Read($buf, 0, $buf.Length)) -gt 0) {
          try { $file.Write($buf, 0, $n) } catch { $writeErr = $_; break }
          $done += $n
          if (((Get-Date) - $shown).TotalMilliseconds -ge 250) { Show; $shown = Get-Date }
        }
      } catch {
        $e = $_.Exception
        while ($e -and $e -isnot [Net.WebException]) { $e = $e.InnerException }
        if ($e -and $e.Response) {
          $after = [string]$e.Response.Headers['Retry-After']
          if ($after -match '^\d+$') { $wait = [math]::Max(2, [math]::Min([int]$after, 30)) }
          $e.Response.Close()
        }
      } finally {
        if ($resp) { $resp.Close() }
      }
      if ($writeErr) { throw ("Couldn't save the download. Is your disk full? " + $writeErr.Exception.Message) }
      $file.Flush()
      if ($done -gt $before) { $lastProgress = Get-Date }
      if ($total -and $done -ge $total) { break }
      if (((Get-Date) - $lastProgress).TotalMinutes -ge 4) { break }
      for ($s = $wait; $s -gt 0; $s--) { Show "server busy, trying again in $s s"; Start-Sleep -Seconds 1 }
    }
    Show
  } finally {
    $file.Close()
    Write-Host ''
  }
  if ($total -eq 0 -or $done -ne $total) {
    throw ('The download server is too busy right now ({0} of {1} MB done). Try again later and it will pick up where it stopped.' -f [math]::Floor($done / 1MB), [math]::Round($total / 1MB))
  }
  Move-Item -LiteralPath $part -Destination $setup -Force
  if (-not (Test-SignedBySpotify $setup)) { throw 'The download is not signed by Spotify, so it was not used.' }

  Write-Host ' Unpacking...' -ForegroundColor Cyan
  $out = Join-Path $tmp 'client'
  (Start-Process -FilePath $setup -ArgumentList ('/extract "{0}"' -f $out) -PassThru -WindowStyle Hidden).WaitForExit()
  $newExe = Join-Path $out 'Spotify.exe'
  if (-not (Test-Path $newExe) -or -not (Test-SignedBySpotify $newExe)) { throw 'Unpacking Spotify failed.' }
  $newVersion = Short ([Diagnostics.FileVersionInfo]::GetVersionInfo($newExe).FileVersion)
  if ($newVersion -ne $pick.Version) { throw "Got Spotify $newVersion instead of $($pick.Version)." }

  Write-Host ' Installing...' -ForegroundColor Cyan
  $installing = $true
  Get-Process | Where-Object { $_.Path -like "$spotifyDir\*" } | Stop-Process -Force
  Start-Sleep -Seconds 2
  if (-not (Test-Path $spotifyDir)) { New-Item -ItemType Directory -Path $spotifyDir | Out-Null }
  foreach ($item in Get-ChildItem -LiteralPath $spotifyDir -Force) {
    if ($item.Name -in 'Users', 'prefs') { continue }
    Remove-Item -LiteralPath $item.FullName -Recurse -Force
  }
  foreach ($item in Get-ChildItem -LiteralPath $out -Force) {
    if ($item.Name -in 'Users', 'prefs' -and (Test-Path -LiteralPath (Join-Path $spotifyDir $item.Name))) { continue }
    Copy-Item -LiteralPath $item.FullName -Destination $spotifyDir -Recurse -Force
  }
  $reg = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\Spotify'
  if (Test-Path $reg) { Set-ItemProperty -Path $reg -Name DisplayVersion -Value $pick.Full }

  if (Test-Path $ini) {
    foreach ($d in 'Backup', 'Extracted') {
      $p = Join-Path $cfgDir $d
      if (Test-Path $p) { Get-ChildItem -LiteralPath $p -Force | Remove-Item -Recurse -Force }
    }
    $t = [IO.File]::ReadAllText($ini)
    $t = [regex]::Replace($t, '(?ms)(^\[Backup\].*?^\s*version\s*=)[^\r\n]*', '$1 ')
    $t = [regex]::Replace($t, '(?ms)(^\[Backup\].*?^\s*with\s*=)[^\r\n]*', '$1 ')
    [IO.File]::WriteAllText($ini, $t)
  }
  Write-Host ''
  Write-Host " Spotify v$($pick.Version) is installed." -ForegroundColor Green
  $rc = 0
} catch {
  Write-Host (' ERROR: ' + $_.Exception.Message) -ForegroundColor Red
  if ($installing) { Write-Host ' If Spotify won''t open now, press S on the main menu to reinstall it.' }
  else { Write-Host ' Nothing was changed. Your Spotify is the same as before.' }
} finally {
  Remove-Item -LiteralPath $tmp -Recurse -Force -ErrorAction SilentlyContinue
}
exit $rc
#END

#PS:versions
function Out($name, $value) { Write-Output ('set "V_' + $name + '=' + ([string]$value -replace '[^\w .,+()-]', '').Trim() + '"') }
function Newer($latest, $have) { try { [version]$latest -gt [version]$have } catch { $false } }
$spotifyDir = Join-Path $env:APPDATA 'Spotify'
$spotifyExe = Join-Path $spotifyDir 'Spotify.exe'
$spxExe = Join-Path $env:LOCALAPPDATA 'spicetify\spicetify.exe'
$cfgDir = Join-Path $env:APPDATA 'spicetify'
$statePath = Join-Path $env:LOCALAPPDATA 'SpicetifyInstaller\state.json'
$spotify = ''; $spx = ''; $mp = ''; $theme = ''; $state = ''; $mode = 'off'; $spotx = ''

if (Test-Path $spotifyExe) { $spotify = [Diagnostics.FileVersionInfo]::GetVersionInfo($spotifyExe).FileVersion }

if (Test-Path $spxExe) {
  $a = @('-v'); if ($env:SPX_BYPASS) { $a = @($env:SPX_BYPASS) + $a }
  $m = [regex]::Match([string](& $spxExe @a 2>$null), '\d+(\.\d+)+')
  if ($m.Success) { $spx = $m.Value }
}

$mpDir = Join-Path $cfgDir 'CustomApps\marketplace'
$mpJs = Join-Path $mpDir 'extension.js'
if (Test-Path $mpJs) {
  $t = [IO.File]::ReadAllText($mpJs)
  $m = [regex]::Match($t, 'Marketplace v(\d+(\.\d+)+)')
  if (-not $m.Success) { $m = [regex]::Match($t, 'version:"(\d+(\.\d+)+)"') }
  if ($m.Success) { $mp = $m.Groups[1].Value }
}

$ini = @{}
$cfg = Join-Path $cfgDir 'config-xpui.ini'
if (Test-Path $cfg) {
  foreach ($line in [IO.File]::ReadAllLines($cfg)) {
    if ($line -match '^\s*(\w+)\s*=\s*(.*?)\s*$' -and -not $ini.ContainsKey($matches[1])) { $ini[$matches[1]] = $matches[2] }
  }
}
if (Test-Path $spxExe) {
  $theme = $ini['current_theme']
  if ($theme -eq 'marketplace') { $theme = 'Picked in Marketplace' }
  elseif (-not $theme) { $theme = 'None' }
  elseif ($ini['color_scheme']) { $theme = $theme + ' - ' + $ini['color_scheme'] }
  if (Test-Path $spotifyExe) {
    if (Test-Path (Join-Path $spotifyDir 'Apps\xpui.spa')) { $state = 'off' }
    elseif (Test-Path (Join-Path $spotifyDir 'Apps\xpui')) { $state = 'on' }
  }
}

if (Test-Path $statePath) {
  try {
    $j = [IO.File]::ReadAllText($statePath) | ConvertFrom-Json
    if ($j.mode -in 'standard', 'max') { $mode = $j.mode }
  } catch { }
}
if ($mode -ne 'max' -and (Test-Path (Join-Path $spotifyDir 'Spotify.dll.bak'))) { $spotx = 'foreign' }

if ($spotify) { Out SPOTIFY "v$spotify" } else { Out SPOTIFY '' }
if ($spx) { Out SPX "v$spx" } elseif (Test-Path $spxExe) { Out SPX 'Installed' } else { Out SPX '' }
if ($mp) { Out MP "v$mp" } elseif (Test-Path $mpDir) { Out MP 'Installed' } else { Out MP '' }
Out THEME $theme
Out STATE $state
Out ADMODE $mode
Out SPOTX $spotx
if ($spx -and (Newer $env:V_LATEST_SPX $spx)) { Out SPX_NEW $env:V_LATEST_SPX } else { Out SPX_NEW '' }
if ($mp -and (Newer $env:V_LATEST_MP $mp)) { Out MP_NEW $env:V_LATEST_MP } else { Out MP_NEW '' }
Write-Output ('set "V_KEY=' + ([string]$env:SPX_KEY -replace '[%"\r\n]', '') + '"')
#END

#PS:install
$ErrorActionPreference = 'Stop'
$SpxUI = New-Object psobject
$SpxUI | Add-Member -MemberType ScriptMethod -Name PromptForChoice -Value {
  param($caption, $message, $choices, $default)
  if ($message -match 'abort the installation') { if ($env:SPX_BYPASS) { return 1 } else { return 0 } }
  if ($message -match 'already installed') { return 1 }
  if ($message -match 'install Spicetify Marketplace') { return 1 }
  return $default
}
function Get-Installer([string]$url) {
  $s = (Invoke-WebRequest -UseBasicParsing -Uri $url).Content
  if ($s -notmatch '\$Host\.UI\.PromptForChoice\(') { Write-Host ' Note: this installer no longer asks the questions this file answers for you.' -ForegroundColor Yellow }
  [scriptblock]::Create(($s -replace '\$Host\.UI\.PromptForChoice\(', '$SpxUI.PromptForChoice('))
}
function Get-LatestSpicetify {
  try {
    $r = Invoke-RestMethod -UseBasicParsing -TimeoutSec 15 -Uri 'https://api.github.com/repos/spicetify/cli/releases/latest'
    if ($r.tag_name -match '^v?(\d+\.\d+\.\d+)$') { return $matches[1] }
  } catch { }
  try {
    $req = [Net.HttpWebRequest]::Create('https://github.com/spicetify/cli/releases/latest')
    $req.AllowAutoRedirect = $false
    $req.Timeout = 15000
    $resp = $req.GetResponse()
    $location = [string]$resp.Headers['Location']
    $resp.Close()
    if ($location -match '/tag/v?(\d+\.\d+\.\d+)$') { return $matches[1] }
  } catch { }
  ''
}
function Get-InstalledSpicetify {
  $exe = Join-Path $env:LOCALAPPDATA 'spicetify\spicetify.exe'
  if (-not (Test-Path $exe)) { return '' }
  $a = @('-v'); if ($env:SPX_BYPASS) { $a = @($env:SPX_BYPASS) + $a }
  $m = [regex]::Match([string](& $exe @a 2>$null), '\d+\.\d+\.\d+')
  if ($m.Success) { $m.Value } else { '' }
}
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
try {
  Write-Host ' STEP 1 of 2: Spicetify' -ForegroundColor Cyan
  $v = Get-LatestSpicetify
  if (-not $v) {
    $v = Get-InstalledSpicetify
    if (-not $v) { throw "GitHub isn't answering right now, so Spicetify can't be downloaded. Try again in a few minutes." }
    Write-Host " GitHub isn't answering right now, so this reinstalls the version you have (v$v)." -ForegroundColor Yellow
  }
  & (Get-Installer 'https://raw.githubusercontent.com/spicetify/cli/main/install.ps1')
  Write-Host ''
  Write-Host ' STEP 2 of 2: Marketplace' -ForegroundColor Cyan
  $mp = Get-Installer 'https://raw.githubusercontent.com/spicetify/marketplace/main/resources/install.ps1'
  if ($env:SPX_BYPASS) { & $mp -BypassAdmin } else { & $mp }
} catch {
  Write-Host ''
  Write-Host (' ERROR: ' + $_.Exception.Message) -ForegroundColor Red
  exit 1
}
exit 0
#END

#PS:addpath
$dir = Join-Path $env:LOCALAPPDATA 'spicetify'
$key = [Microsoft.Win32.Registry]::CurrentUser.OpenSubKey('Environment', $true)
$path = [string]$key.GetValue('Path', '', 'DoNotExpandEnvironmentNames')
$parts = @($path -split ';' | Where-Object { $_ })
$has = $parts | Where-Object { [Environment]::ExpandEnvironmentVariables($_).TrimEnd('\') -ieq $dir }
if ($has) {
  Write-Host ' The setting was already right.' -ForegroundColor Green
} else {
  $key.SetValue('Path', (($parts + $dir) -join ';'), 'ExpandString')
  [Environment]::SetEnvironmentVariable('SPX_REFRESH', '1', 'User')
  [Environment]::SetEnvironmentVariable('SPX_REFRESH', $null, 'User')
  Write-Host ' FIXED! The "spicetify" command will work now.' -ForegroundColor Green
}
$key.Close()
#END

#PS:removepath
$dir = Join-Path $env:LOCALAPPDATA 'spicetify'
$key = [Microsoft.Win32.Registry]::CurrentUser.OpenSubKey('Environment', $true)
$path = [string]$key.GetValue('Path', '', 'DoNotExpandEnvironmentNames')
$parts = @($path -split ';' | Where-Object { $_ })
$keep = @($parts | Where-Object { [Environment]::ExpandEnvironmentVariables($_).TrimEnd('\') -ine $dir })
if ($keep.Count -ne $parts.Count) {
  $key.SetValue('Path', ($keep -join ';'), 'ExpandString')
  [Environment]::SetEnvironmentVariable('SPX_REFRESH', '1', 'User')
  [Environment]::SetEnvironmentVariable('SPX_REFRESH', $null, 'User')
}
$key.Close()
#END

#PS:autostart
$mode = [string]$env:SPX_AUTOSTART
$run = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run'
$approved = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved\Run'
if ($mode -eq 'status') {
  $on = [bool](Get-ItemProperty -Path $run -Name 'Spotify' -ErrorAction SilentlyContinue)
  $b = (Get-ItemProperty -Path $approved -Name 'Spotify' -ErrorAction SilentlyContinue).Spotify
  if ($b -and $b.Length -and ($b[0] -band 1)) { $on = $false }
  $prefs = Join-Path $env:APPDATA 'Spotify\prefs'
  if ((Test-Path -LiteralPath $prefs) -and ([IO.File]::ReadAllText($prefs) -match '(?m)^app\.autostart-mode="off"')) { $on = $false }
  if ($on) { 'On' } else { 'Off' }
  exit 0
}
if ($mode -notin 'on', 'off') { exit 1 }
$running = @(Get-Process -Name Spotify -ErrorAction SilentlyContinue)
$spotify = $running | ForEach-Object { $_.Path } | Where-Object { $_ -and $_ -like '*\Spotify.exe' } | Select-Object -First 1
if (-not $spotify) { $spotify = Join-Path $env:APPDATA 'Spotify\Spotify.exe' }
if (-not (Test-Path -LiteralPath $spotify)) { Write-Host ' Spotify is not installed in the usual place, so this could not be changed.'; exit 1 }
$prefs = Join-Path (Split-Path $spotify) 'prefs'
if ($running.Count) {
  & (Join-Path $env:SystemRoot 'System32\taskkill.exe') /im Spotify.exe 2>&1 | Out-Null
  for ($i = 0; $i -lt 32 -and (Get-Process -Name Spotify -ErrorAction SilentlyContinue); $i++) { Start-Sleep -Milliseconds 250 }
  Get-Process -Name Spotify -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
  for ($i = 0; $i -lt 40 -and (Get-Process -Name Spotify -ErrorAction SilentlyContinue); $i++) { Start-Sleep -Milliseconds 250 }
  if (Get-Process -Name Spotify -ErrorAction SilentlyContinue) { Write-Host ' Spotify would not close. Close it yourself and try again.'; exit 1 }
}
try {
  $t = ''
  if (Test-Path -LiteralPath $prefs) { $t = [IO.File]::ReadAllText($prefs) }
  $t = [regex]::Replace($t, '(?m)^app\.autostart-(mode|configured)=.*(\r?\n|$)', '')
  if ($mode -eq 'off') {
    if ($t.Length -and -not $t.EndsWith("`n")) { $t += "`n" }
    $t += "app.autostart-configured=true`napp.autostart-mode=`"off`"`n"
  }
  $tmp = "$prefs.tmp"
  [IO.File]::WriteAllText($tmp, $t, (New-Object Text.UTF8Encoding $false))
  Move-Item -LiteralPath $tmp -Destination $prefs -Force
} catch {
  Write-Host " Couldn't change Spotify's startup setting: $($_.Exception.Message)"
  Start-Process -FilePath $spotify -WorkingDirectory (Split-Path $spotify) -ArgumentList '--minimized'
  exit 1
}
Start-Process -FilePath $spotify -WorkingDirectory (Split-Path $spotify) -ArgumentList '--minimized'
if ($mode -eq 'off') { Write-Host ' Spotify will no longer open when your PC starts.'; exit 0 }
Write-Host ' Spotify will open (minimized) when your PC starts.'
$b = (Get-ItemProperty -Path $approved -Name 'Spotify' -ErrorAction SilentlyContinue).Spotify
if ($b -and $b.Length -and ($b[0] -band 1)) {
  Write-Host ' Windows has Spotify switched off in Task Manager > Startup apps.'
  Write-Host ' Switch it on there too, or Windows will still skip it.'
}
exit 0
#END

#PS:shortcuts
$target = $env:SPX_TARGET
$spotify = Join-Path $env:APPDATA 'Spotify\Spotify.exe'
$spx = Join-Path $env:LOCALAPPDATA 'spicetify\spicetify.exe'
$engine = Join-Path $env:LOCALAPPDATA 'SpicetifyInstaller\engine.ps1'
$ps = Join-Path $env:SystemRoot 'System32\WindowsPowerShell\v1.0\powershell.exe'
$ownName = 'Spotify (Ad-free).lnk'
$wanted = if ($target -eq 'engine') { 'adfree' } else { 'spotify' }
function Kind($path, $arguments) {
  if ($path -ieq $spotify) { return 'spotify' }
  if ($path -ieq $spx -and $arguments -match '\bauto\b') { return 'spicetify' }
  if ($path -ieq $ps -and $arguments -match 'SpicetifyInstaller\\engine\.ps1') { return 'engine' }
  ''
}
$sh = New-Object -ComObject WScript.Shell
$programs = [Environment]::GetFolderPath('Programs')
$desktop = [Environment]::GetFolderPath('Desktop')
$dirs = @(
  $desktop,
  [Environment]::GetFolderPath('CommonDesktopDirectory'),
  $programs,
  [Environment]::GetFolderPath('CommonPrograms'),
  (Join-Path $env:APPDATA 'Microsoft\Internet Explorer\Quick Launch\User Pinned')
) | Where-Object { $_ -and (Test-Path -LiteralPath $_) } | Select-Object -Unique
$desktops = @($desktop, [Environment]::GetFolderPath('CommonDesktopDirectory'))
$count = 0
$own = @()
foreach ($d in $dirs) {
  $found = if ($d -notin $desktops) { Get-ChildItem -LiteralPath $d -Filter '*.lnk' -Recurse -ErrorAction SilentlyContinue } else { Get-ChildItem -LiteralPath $d -Filter '*.lnk' -Recurse -Depth 1 -ErrorAction SilentlyContinue }
  foreach ($f in $found) {
    if ($f.Name -ieq $ownName) { $own += $f.FullName; continue }
    $lnk = $sh.CreateShortcut($f.FullName)
    if ((Kind $lnk.TargetPath $lnk.Arguments) -notin 'spicetify', 'engine') { continue }
    $lnk.TargetPath = $spotify; $lnk.Arguments = ''; $lnk.WorkingDirectory = Split-Path $spotify; $lnk.WindowStyle = 1; $lnk.IconLocation = "$spotify,0"
    try { $lnk.Save(); $count++ } catch { Write-Host " Couldn't put back the Spotify shortcut $($f.FullName): $($_.Exception.Message)" }
  }
}
$run = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run'
$val = [string](Get-ItemProperty -Path $run -Name 'Spotify' -ErrorAction SilentlyContinue).Spotify
if ($val -and ($val -match 'SpicetifyInstaller\\engine\.ps1' -or $val -match 'spicetify\.exe"?\s+auto')) {
  try { Set-ItemProperty -Path $run -Name 'Spotify' -Value ('"' + $spotify + '" --autostart --minimized'); $count++ } catch { Write-Host " Couldn't put back Spotify's autostart: $($_.Exception.Message)" }
}
if ($wanted -eq 'adfree') {
  $paths = @($own)
  if (-not $paths.Count -and -not $env:SPX_NO_NEW_LINK) { $paths = @((Join-Path $programs $ownName), (Join-Path $desktop $ownName)) }
  $made = 0
  foreach ($p in $paths) {
    $lnk = $sh.CreateShortcut($p)
    if ($lnk.TargetPath -ieq $ps -and $lnk.Arguments -match 'SpicetifyInstaller\\engine\.ps1' -and (Test-Path -LiteralPath $p)) { $made++; continue }
    $lnk.TargetPath = $ps
    $lnk.Arguments = '-NoProfile -ExecutionPolicy RemoteSigned -File "' + $engine + '" launch'
    $lnk.WorkingDirectory = Split-Path $spotify
    $lnk.WindowStyle = 7
    $lnk.IconLocation = "$spotify,0"
    $lnk.Description = 'Opens Spotify and sets up ad blocking again after a Spotify update'
    try { $lnk.Save(); $made++; $count++ } catch { Write-Host " Couldn't make the shortcut $p`: $($_.Exception.Message)" }
  }
  if ($made -and (Test-Path -LiteralPath $engine)) { & $ps -NoProfile -NonInteractive -ExecutionPolicy RemoteSigned -File $engine shortcuts }
  if ($paths.Count -and -not $made) { Write-Host ' Your antivirus may have blocked the "Spotify (Ad-free)" shortcut. Spotify still works; open it normally.' }
} else {
  foreach ($p in $own) { Remove-Item -LiteralPath $p -Force -ErrorAction SilentlyContinue; $count++ }
}
$startup = [Environment]::GetFolderPath('Startup')
if ($startup) { Remove-Item -LiteralPath (Join-Path $startup $ownName) -Force -ErrorAction SilentlyContinue }
Remove-Item -LiteralPath (Join-Path $env:LOCALAPPDATA 'SpicetifyInstaller\autostart.txt') -Force -ErrorAction SilentlyContinue
try { [IO.File]::WriteAllText((Join-Path $env:LOCALAPPDATA 'SpicetifyInstaller\shortcuts.txt'), $wanted) } catch { }
#END

#PS:engine
param(
  [ValidateSet('launch', 'standard', 'max', 'off', 'status', 'prepare', 'check', 'update', 'background', 'autoupdate', 'shortcuts')]
  [string]$Action = 'launch',
  [switch]$NoStart,
  [switch]$Force,
  [switch]$Autostart,
  [string]$Value = ''
)

$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
# Older Windows 10 builds don't offer TLS 1.2 by default, and GitHub needs it. 0 means Windows picks.
if ([int][Net.ServicePointManager]::SecurityProtocol -ne 0) { [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor 3072 }

$Base = Join-Path $env:LOCALAPPDATA 'SpicetifyInstaller'
$StatePath = Join-Path $Base 'state.json'
$LogPath = Join-Path $Base 'engine.log'
$CacheDir = Join-Path $Base 'cache'
$StageDir = Join-Path $Base 'staged'
$PrevDir = Join-Path $Base 'previous'
$InstDir = Join-Path $Base 'installer'
$SpotifyDir = Join-Path $env:APPDATA 'Spotify'
$SpotifyExe = Join-Path $SpotifyDir 'Spotify.exe'
$AppId = 'SpicyEasy.Spotify'
$WindowSeconds = 20
$AppsDir = Join-Path $SpotifyDir 'Apps'
$Spa = Join-Path $AppsDir 'xpui.spa'
$OrigDir = Join-Path $Base 'original'
$SpotifyUpdateDir = [IO.Path]::Combine($env:LOCALAPPDATA, 'Spotify', 'Update')
$SpxDir = Join-Path $env:LOCALAPPDATA 'spicetify'
$SpxExe = Join-Path $SpxDir 'spicetify.exe'
$SpxCfgDir = Join-Path $env:APPDATA 'spicetify'
$SpxIni = Join-Path $SpxCfgDir 'config-xpui.ini'
$SpxRaw = [IO.Path]::Combine($SpxCfgDir, 'Extracted', 'Raw', 'xpui')
$MarketDir = [IO.Path]::Combine($SpxCfgDir, 'CustomApps', 'marketplace')
$ExtName = 'adfree.js'
$EngineFiles = @('engine.ps1', 'adfree.js', 'adfree-patch.ini', 'update-key.xml')
$PatchFiles = @('xpui.js', 'xpui-modules.js', 'xpui-snapshot.js')
$PatchKey = '^\s*[\w\-~\.]+_(?:find|repl|repl_all)_90\d\s*='
$CheckHours = 12
$OpenCheckSeconds = 6
$RetryHours = 6
$WatchMinutes = 10
$UserAgent = 'SpicetifyInstaller'
$SpotxSources = @(
  @{ Url = 'https://raw.githubusercontent.com/SpotX-Official/SpotX/main/run.ps1'; Mirror = $false },
  @{ Url = 'https://spotx-official.github.io/SpotX/run.ps1'; Mirror = $true }
)
$SpotxMain = 'https://raw.githubusercontent.com/SpotX-Official/SpotX/main'
$SpotxParts = @(@{ Path = 'run.ps1'; Look = 'SpotX' }, @{ Path = 'patches/patches.json'; Look = '^\s*\{' })
$Quiet = $Action -in 'background', 'check'
$script:Mutex = $null
$script:SpotxTemp = ''
$AntivirusText = 'Your antivirus blocked SpotX, the part of Max that changes Spotify''s own files.'
$script:Closed = $false
$script:SpotxBlocked = $false
$script:Locked = $false

function Write-Log($text) {
  try { [IO.File]::AppendAllText($LogPath, ('{0:yyyy-MM-dd HH:mm:ss} [{1}] {2}' -f (Get-Date), $Action, $text) + [Environment]::NewLine) } catch { }
}

function Say($text, $color = 'Gray') {
  if (-not $Quiet) { Write-Host " $text" -ForegroundColor $color }
  Write-Log $text
}

function Limit-Log {
  try {
    $f = Get-Item -LiteralPath $LogPath -ErrorAction Stop
    if ($f.Length -gt 524288) {
      $keep = [IO.File]::ReadAllLines($LogPath) | Select-Object -Last 2000
      [IO.File]::WriteAllLines($LogPath, [string[]]$keep)
    }
  } catch { }
}

function Test-SafeUrl($u) { ([string]$u -match '^https://[\w.\-]+(:\d+)?/') -or ([string]$u -match '^http://127\.0\.0\.1(:\d+)?/') }

function Write-Atomic($path, $text, [switch]$Bom) {
  $dir = Split-Path -Parent $path
  if (-not (Test-Path -LiteralPath $dir)) { New-Item -ItemType Directory -Path $dir -Force | Out-Null }
  $tmp = $path + '.' + [guid]::NewGuid().ToString('N') + '.tmp'
  [IO.File]::WriteAllText($tmp, $text, (New-Object Text.UTF8Encoding ([bool]$Bom)))
  Move-Item -LiteralPath $tmp -Destination $path -Force
}

function Read-State {
  $s = [ordered]@{
    mode = 'off'; blockUpdates = $false; defender = $false; spotifyVersion = ''; spotxCommit = ''; spotxId = ''; latestSpotx = ''; spotxBlocked = $false
    autoUpdate = $true; lastCheck = ''; updateUrl = ''; installerBuild = 0; pendingApply = $false
    skip = ''; heldUpdates = ''; latestSpicetify = ''; latestMarketplace = ''; latestInstaller = ''; latestInstallerBuild = 0
  }
  if (Test-Path -LiteralPath $StatePath) {
    try {
      $j = [IO.File]::ReadAllText($StatePath) | ConvertFrom-Json
      foreach ($p in $j.PSObject.Properties) { $s[$p.Name] = $p.Value }
    } catch { }
  }
  if ($env:SPX_BLOCKUPD -match '^[01]$') { $s.blockUpdates = $env:SPX_BLOCKUPD -eq '1' }
  if ($env:SPX_DEFENDER -match '^[01]$') { $s.defender = $env:SPX_DEFENDER -eq '1' }
  if (Test-SafeUrl $env:SPX_UPDATE_URL) { $s.updateUrl = $env:SPX_UPDATE_URL }
  if ($env:SPX_BUILD -match '^\d+$' -and [int]$env:SPX_BUILD -gt [int]$s.installerBuild) { $s.installerBuild = [int]$env:SPX_BUILD }
  $s
}

function Save-State($s) {
  Write-Atomic $StatePath ($s | ConvertTo-Json)
  Write-LatestCache $s
}

function Enter-Lock([int]$Seconds = 600) {
  if ($script:Locked) { return $true }
  if (-not $script:Mutex) { $script:Mutex = New-Object Threading.Mutex($false, 'Local\SpicetifyInstallerEngine') }
  try { $script:Locked = $script:Mutex.WaitOne($Seconds * 1000) } catch [Threading.AbandonedMutexException] { $script:Locked = $true }
  $script:Locked
}

function Exit-Lock {
  if ($script:Locked) {
    try { $script:Mutex.ReleaseMutex() } catch { }
    $script:Locked = $false
  }
}

function Get-SpotifyVersion {
  if (-not (Test-Path -LiteralPath $SpotifyExe)) { return '' }
  [string][Diagnostics.FileVersionInfo]::GetVersionInfo($SpotifyExe).FileVersion
}

function Test-Applied { (Test-Path -LiteralPath (Join-Path $AppsDir 'xpui')) -and -not (Test-Path -LiteralPath $Spa) }

function Test-SpotifyRunning { [bool](Get-Process -Name Spotify -ErrorAction SilentlyContinue) }

# True when Spotify only sits in the tray and plays nothing, so it can be restarted without anyone noticing. Its window is titled after the song while music plays.
function Test-SpotifyIdle {
  try {
    $ids = [int[]]@(Get-Process -Name Spotify -ErrorAction SilentlyContinue | ForEach-Object { $_.Id })
    if (-not $ids.Count) { return $false }
    if (-not ('SpicetifyInstaller.SpotifyWindows' -as [type])) {
      Add-Type -ErrorAction Stop -TypeDefinition @'
using System;
using System.Collections.Generic;
using System.Runtime.InteropServices;
using System.Text;
namespace SpicetifyInstaller {
  public static class SpotifyWindows {
    delegate bool Callback(IntPtr h, IntPtr l);
    [DllImport("user32.dll")] static extern bool EnumWindows(Callback c, IntPtr l);
    [DllImport("user32.dll")] static extern uint GetWindowThreadProcessId(IntPtr h, out uint id);
    [DllImport("user32.dll")] static extern bool IsWindowVisible(IntPtr h);
    [DllImport("user32.dll", CharSet = CharSet.Unicode)] static extern int GetWindowText(IntPtr h, StringBuilder s, int n);
    [DllImport("user32.dll", CharSet = CharSet.Unicode)] static extern int GetClassName(IntPtr h, StringBuilder s, int n);
    public static string[] List(int[] ids) {
      var found = new List<string>();
      EnumWindows((h, l) => {
        uint id;
        GetWindowThreadProcessId(h, out id);
        if (Array.IndexOf(ids, (int)id) < 0) return true;
        var name = new StringBuilder(256);
        var title = new StringBuilder(512);
        GetClassName(h, name, 256);
        GetWindowText(h, title, 512);
        if (name.ToString().StartsWith("Chrome_WidgetWin") && title.Length > 0) found.Add((IsWindowVisible(h) ? "1" : "0") + title);
        return true;
      }, IntPtr.Zero);
      return found.ToArray();
    }
  }
}
'@
    }
    $windows = @([SpicetifyInstaller.SpotifyWindows]::List($ids))
    $windows.Count -gt 0 -and -not @($windows | Where-Object { $_ -notmatch '^0Spotify( Free| Premium)?$' }).Count
  } catch {
    Write-Log "Could not tell if Spotify is idle: $($_.Exception.Message)"
    $false
  }
}

function Test-SpotifyBusy { (Test-SpotifyRunning) -and -not (Test-SpotifyIdle) }

function Test-SpotifyUpdatePending {
  if (-not (Test-Path -LiteralPath $SpotifyUpdateDir -PathType Container)) { return $false }
  [bool](Get-ChildItem -LiteralPath $SpotifyUpdateDir -File -Recurse -ErrorAction SilentlyContinue | Select-Object -First 1)
}

function Test-SpotxPatched {
  if (-not (Test-Path -LiteralPath $Spa)) { return $false }
  Add-Type -AssemblyName System.IO.Compression.FileSystem
  $zip = $null
  try {
    $zip = [IO.Compression.ZipFile]::OpenRead($Spa)
    $entry = $zip.GetEntry('xpui.js')
    if (-not $entry) { return $false }
    $r = New-Object IO.StreamReader($entry.Open())
    try { $head = $r.ReadToEnd() } finally { $r.Dispose() }
    return $head -match 'patched by spotx'
  } catch { return $false } finally { if ($zip) { $zip.Dispose() } }
}

function Stop-Spotify {
  if (-not (Test-SpotifyRunning)) { return }
  $ErrorActionPreference = 'Continue'
  & (Join-Path $env:SystemRoot 'System32\taskkill.exe') /im Spotify.exe 2>&1 | Out-Null
  $ErrorActionPreference = 'Stop'
  for ($i = 0; $i -lt 40 -and (Test-SpotifyRunning); $i++) { Start-Sleep -Milliseconds 250 }
  Get-Process -ErrorAction SilentlyContinue | Where-Object { $_.Path -and $_.Path.StartsWith($SpotifyDir + [IO.Path]::DirectorySeparatorChar, [StringComparison]::OrdinalIgnoreCase) } | Stop-Process -Force -ErrorAction SilentlyContinue
  for ($i = 0; $i -lt 20 -and (Test-SpotifyRunning); $i++) { Start-Sleep -Milliseconds 250 }
}

function Test-Damaged($path) {
  if (-not (Test-Path -LiteralPath $path)) { return $false }
  (Get-AuthenticodeSignature -LiteralPath $path -ErrorAction SilentlyContinue).Status -eq 'HashMismatch'
}

function Remove-StrayXpuiFolder {
  $dir = Join-Path (Join-Path $SpotifyDir 'Apps') 'xpui'
  if ((Test-Path -LiteralPath $Spa) -and (Test-Path -LiteralPath $dir)) { Remove-Item -LiteralPath $dir -Recurse -Force }
}

function Invoke-Spx {
  if (-not (Test-Path -LiteralPath $SpxExe)) { throw 'Spicetify is not installed.' }
  $a = @()
  if ($env:SPX_BYPASS) { $a += $env:SPX_BYPASS }
  $a += $args
  $ErrorActionPreference = 'Continue'
  if ($Quiet) { & $SpxExe @a 2>&1 | ForEach-Object { Write-Log ([string]$_) } }
  else { & $SpxExe @a | Out-Host }
  $LASTEXITCODE
}

function Invoke-SpxRestore {
  $bak = Join-Path $AppsDir 'xpui.bak'
  $stash = Join-Path $Base 'xpui.bak.keep'
  $kept = $false
  if (Test-Path -LiteralPath $bak) {
    Copy-Item -LiteralPath $bak -Destination $stash -Force
    $kept = $true
  }
  $rc = Invoke-Spx -n restore
  if ($kept) {
    if (-not (Test-Path -LiteralPath $bak)) { Move-Item -LiteralPath $stash -Destination $bak -Force }
    else { Remove-Item -LiteralPath $stash -Force -ErrorAction SilentlyContinue }
  }
  $rc
}

function Set-IniValues($section, $values) {
  if (-not (Test-Path -LiteralPath $SpxIni)) { return }
  $lines = New-Object Collections.Generic.List[string]
  $lines.AddRange([string[]][IO.File]::ReadAllLines($SpxIni))
  $start = -1
  $end = $lines.Count
  for ($i = 0; $i -lt $lines.Count; $i++) {
    if ($lines[$i] -match '^\s*\[(.+?)\]\s*$') {
      if ($start -ge 0) { $end = $i; break }
      if ($matches[1] -eq $section) { $start = $i }
    }
  }
  if ($start -lt 0) {
    if ($lines.Count -and $lines[$lines.Count - 1].Trim()) { $lines.Add('') }
    $lines.Add("[$section]")
    $start = $lines.Count - 1
    $end = $lines.Count
  }
  $changed = $false
  foreach ($k in $values.Keys) {
    $line = "$k = $($values[$k])"
    $found = $false
    for ($i = $start + 1; $i -lt $end; $i++) {
      if ($lines[$i] -match "^\s*$([regex]::Escape($k))\s*=") {
        $found = $true
        if ($lines[$i] -ne $line) { $lines[$i] = $line; $changed = $true }
        break
      }
    }
    if (-not $found) {
      $at = $end
      while ($at -gt $start + 1 -and -not $lines[$at - 1].Trim()) { $at-- }
      $lines.Insert($at, $line)
      $end++
      $changed = $true
    }
  }
  if ($changed) { [IO.File]::WriteAllLines($SpxIni, $lines, (New-Object Text.UTF8Encoding $false)) }
}

function Set-CliDefaults {
  if (-not (Test-Path -LiteralPath $SpxExe)) { return }
  if (-not (Test-Path -LiteralPath $SpxIni)) { $null = Invoke-Spx config }
  Set-IniValues 'Setting' ([ordered]@{ check_spicetify_update = '0' })
  Set-IniValues 'Preprocesses' ([ordered]@{ disable_sentry = '1'; disable_ui_logging = '1' })
}

function Test-ExtensionCurrent {
  $src = Join-Path $Base $ExtName
  $dst = [IO.Path]::Combine($SpxCfgDir, 'Extensions', $ExtName)
  if (-not (Test-Path -LiteralPath $src) -or -not (Test-Path -LiteralPath $dst)) { return $false }
  $a = [IO.File]::ReadAllBytes($src)
  $b = [IO.File]::ReadAllBytes($dst)
  if ($a.Length -ne $b.Length) { return $false }
  [Linq.Enumerable]::SequenceEqual($a, $b)
}

function Install-Extension {
  $src = Join-Path $Base $ExtName
  if (-not (Test-Path -LiteralPath $src)) { throw "The Adfree extension file is missing from $Base." }
  $dir = Join-Path $SpxCfgDir 'Extensions'
  New-Item -ItemType Directory -Path $dir -Force | Out-Null
  Copy-Item -LiteralPath $src -Destination (Join-Path $dir $ExtName) -Force
  $listed = (Test-Path -LiteralPath $SpxIni) -and ([IO.File]::ReadAllText($SpxIni) -match "(?m)^\s*extensions\s*=.*\b$([regex]::Escape($ExtName))")
  if (-not $listed) { $null = Invoke-Spx config extensions $ExtName }
}

function Remove-Extension {
  if (Test-Path -LiteralPath $SpxIni) {
    if ([IO.File]::ReadAllText($SpxIni) -match "(?m)^\s*extensions\s*=.*\b$([regex]::Escape($ExtName))") {
      $null = Invoke-Spx config extensions "$ExtName-"
    }
  }
  Remove-Item -LiteralPath ([IO.Path]::Combine($SpxCfgDir, 'Extensions', $ExtName)) -Force -ErrorAction SilentlyContinue
}

function Get-PatchLines {
  $tmpl = Join-Path $Base 'adfree-patch.ini'
  if (-not (Test-Path -LiteralPath $tmpl)) { throw "The patch list is missing from $Base." }
  $pairs = @()
  $lines = [IO.File]::ReadAllLines($tmpl)
  for ($i = 0; $i -lt $lines.Count; $i++) {
    if ($lines[$i] -match '^@_find_(\d+)\s*=\s*(.*)$') {
      $n = $matches[1]; $find = $matches[2]
      $repl = $lines[$i + 1]
      if ($repl -notmatch "^@_repl(_all)?_$n\s*=\s*(.*)$") { throw "Patch $n has no replacement line." }
      $pairs += [pscustomobject]@{ N = $n; Find = $find; All = [bool]$matches[1]; Repl = $matches[2] }
    }
  }
  $out = New-Object Collections.Generic.List[string]
  foreach ($file in $PatchFiles) {
    $path = Join-Path $SpxRaw $file
    if (-not (Test-Path -LiteralPath $path)) { continue }
    $text = [IO.File]::ReadAllText($path)
    foreach ($p in $pairs) {
      if (-not [regex]::IsMatch($text, $p.Find)) { continue }
      $kind = if ($p.All) { 'repl_all' } else { 'repl' }
      $out.Add("$($file)_find_$($p.N) = $($p.Find)")
      $out.Add("$($file)_$($kind)_$($p.N) = $($p.Repl)")
    }
  }
  , $out
}

function Set-Patches([switch]$Remove) {
  if (-not (Test-Path -LiteralPath $SpxIni)) { return 0 }
  $new = @()
  if (-not $Remove) { $new = Get-PatchLines }
  $lines = New-Object Collections.Generic.List[string]
  foreach ($l in [IO.File]::ReadAllLines($SpxIni)) { if ($l -notmatch $PatchKey) { $lines.Add($l) } }
  if ($new.Count) {
    $at = -1
    for ($i = 0; $i -lt $lines.Count; $i++) { if ($lines[$i] -match '^\s*\[Patch\]\s*$') { $at = $i; break } }
    if ($at -lt 0) {
      if ($lines.Count -and $lines[$lines.Count - 1].Trim()) { $lines.Add('') }
      $lines.Add('[Patch]')
      $at = $lines.Count - 1
    }
    $lines.InsertRange($at + 1, [string[]]$new)
  }
  [IO.File]::WriteAllLines($SpxIni, $lines, (New-Object Text.UTF8Encoding $false))
  $new.Count / 2
}

function Ensure-Backup {
  if (Test-Applied) { $null = Invoke-SpxRestore }
  if (-not (Test-Path -LiteralPath $Spa)) { throw 'Spotify''s xpui.spa is missing. Reinstall Spotify with S on the main menu.' }
  if ((Invoke-Spx -n backup) -ne 0) { throw 'Spicetify could not back up Spotify.' }
}

# True when an antivirus took a finished download away or won't let it be read. 225 and 226 are Windows' own "contains a virus" errors.
function Test-FileBlocked($file) {
  try {
    $f = [IO.File]::OpenRead($file)
    try { $null = $f.ReadByte() } finally { $f.Dispose() }
    $false
  } catch { Test-BlockError $_.Exception }
}

function Test-BlockError($e) {
  while ($e) {
    if ($e -is [UnauthorizedAccessException] -or $e -is [IO.FileNotFoundException] -or ($e.HResult -band 0xFFFF) -in 225, 226) { return $true }
    $e = $e.InnerException
  }
  $false
}

function Get-SpotxScript {
  # The antivirus can hold a blocked folder for a moment, so the next run clears what it left.
  Get-ChildItem -LiteralPath $env:TEMP -Directory -Filter 'spx-spotx-*' -ErrorAction SilentlyContinue |
    Where-Object { $_.LastWriteTime -lt (Get-Date).AddHours(-1) } |
    Remove-Item -Recurse -Force -ErrorAction SilentlyContinue
  $dir = Join-Path $env:TEMP ('spx-spotx-' + [guid]::NewGuid().ToString('N'))
  New-Item -ItemType Directory -Path $dir | Out-Null
  foreach ($src in $SpotxSources) {
    try {
      $file = Join-Path $dir 'run.ps1'
      Invoke-WebRequest -UseBasicParsing -TimeoutSec 60 -UserAgent $UserAgent -Uri $src.Url -OutFile $file
      $body = [IO.File]::ReadAllText($file)
      if ($body -notmatch 'SpotX' -or $body.Length -lt 100000) { throw 'unexpected file' }
      $commit = ''
      try {
        $c = Invoke-RestMethod -UseBasicParsing -TimeoutSec 10 -UserAgent $UserAgent -Uri 'https://api.github.com/repos/SpotX-Official/SpotX/commits/main'
        $commit = ('{0} ({1:yyyy-MM-dd})' -f $c.sha.Substring(0, 7), [datetime]$c.commit.committer.date)
      } catch { }
      return [pscustomobject]@{ Dir = $dir; File = $file; Mirror = $src.Mirror; Commit = $commit }
    } catch {
      Say "Could not download SpotX from $($src.Url): $($_.Exception.Message)" 'Yellow'
      # The antivirus has decided, so the mirror isn't tried.
      if (Test-BlockError $_.Exception) { $script:SpotxBlocked = $true; break }
    }
  }
  Remove-Item -LiteralPath $dir -Recurse -Force -ErrorAction SilentlyContinue
  if ($script:SpotxBlocked) { throw $AntivirusText }
  throw 'SpotX could not be downloaded from GitHub or its mirror.'
}

function Get-SpotxPartId([byte[]]$bytes, $look) {
  if ([Text.Encoding]::UTF8.GetString($bytes).TrimStart([char]0xFEFF) -notmatch $look) { throw 'unexpected SpotX file' }
  $sha = [Security.Cryptography.SHA256]::Create()
  try { [BitConverter]::ToString($sha.ComputeHash($bytes), 0, 8) -replace '-', '' } finally { $sha.Dispose() }
}

# Fingerprint of the two files that decide what SpotX does. Pass the run.ps1 that is about to run to use that one. Read as plain files, so GitHub's API limit doesn't matter.
function Get-SpotxId($script) {
  try {
    $ids = foreach ($part in $SpotxParts) {
      if ($script -and $part.Path -eq 'run.ps1') {
        $bytes = [IO.File]::ReadAllBytes($script)
      } else {
        $resp = Invoke-WebRequest -UseBasicParsing -TimeoutSec 30 -UserAgent $UserAgent -Uri "$SpotxMain/$($part.Path)"
        $bytes = $resp.RawContentStream.ToArray()
      }
      Get-SpotxPartId $bytes $part.Look
    }
    $ids -join '-'
  } catch {
    Write-Log "SpotX version check failed: $($_.Exception.Message)"
    ''
  }
}

function Test-SpotxOutdated($state) {
  if ($state.mode -ne 'max') { return $false }
  if ($state.spotxBlocked) { return $Action -eq 'update' }
  if (-not $state.latestSpotx -or $state.latestSpotx -eq [string]$state.spotxId) { return $false }
  # "Check and update now" always tries again.
  $Action -eq 'update' -or -not (Get-Holds $state).Contains("spotx:$($state.latestSpotx)")
}

function Invoke-SpotX($state, $s, [switch]$Unattended) {
  try {
    $id = if ($s.Mirror) { '' } else { Get-SpotxId $s.File }
    $a = @('-NoProfile')
    if ($Unattended) { $a += '-NonInteractive' }
    $a += @('-ExecutionPolicy', 'Bypass', '-File', $s.File,
      '-SpotifyPath', $SpotifyDir, '-new_theme', '-no_pause', '-no_shortcut', '-sendversion_off', '-podcasts_on')
    if ($state.blockUpdates) { $a += '-block_update_on' } else { $a += '-block_update_off' }
    if ($Unattended -or -not $state.defender) { $a += '-defender_exclusions_off' }
    if ($s.Mirror) { $a += '-mirror' }
    Say "Running SpotX $($s.Commit)" 'Cyan'
    $ErrorActionPreference = 'Continue'
    if ($Quiet) { & (Join-Path $PSHOME 'powershell.exe') @a 2>&1 | ForEach-Object { Write-Log ([string]$_) } }
    else { & (Join-Path $PSHOME 'powershell.exe') @a | Out-Host }
    $code = $LASTEXITCODE
    $ErrorActionPreference = 'Stop'
    if (-not (Test-SpotxPatched)) {
      if (Test-FileBlocked $s.File) {
        $script:SpotxBlocked = $true
        $state.spotxBlocked = $true
        Save-State $state
        throw $AntivirusText
      }
      throw "SpotX did not finish patching Spotify (exit code $code)."
    }
    $state.spotxBlocked = $false
    $state.spotxCommit = $s.Commit
    $state.spotxId = $id
    $state.latestSpotx = $id
  } finally {
    Remove-Item -LiteralPath $s.Dir -Recurse -Force -ErrorAction SilentlyContinue
  }
}

function Save-Original {
  if (-not (Test-Path -LiteralPath $Spa) -or (Test-SpotxPatched)) { return }
  $ver = Join-Path $OrigDir 'version.txt'
  if ((Test-Path -LiteralPath (Join-Path $OrigDir 'xpui.spa')) -and (Test-Path -LiteralPath $ver) -and
      ([IO.File]::ReadAllText($ver)).Trim() -eq (Get-SpotifyVersion)) { return }
  New-Item -ItemType Directory -Force -Path $OrigDir | Out-Null
  $tmp = Join-Path $OrigDir 'xpui.spa.tmp'
  Copy-Item -LiteralPath $Spa -Destination $tmp -Force
  Move-Item -LiteralPath $tmp -Destination (Join-Path $OrigDir 'xpui.spa') -Force
  [IO.File]::WriteAllText((Join-Path $OrigDir 'version.txt'), (Get-SpotifyVersion))
}

function Restore-Original {
  $keep = Join-Path $OrigDir 'xpui.spa'
  $ver = Join-Path $OrigDir 'version.txt'
  if (-not (Test-Path -LiteralPath $keep) -or -not (Test-Path -LiteralPath $ver)) { return $false }
  if (([IO.File]::ReadAllText($ver)).Trim() -ne (Get-SpotifyVersion)) { return $false }
  Copy-Item -LiteralPath $keep -Destination $Spa -Force
  $true
}

function Restore-SpotX {
  $pairs = @(
    @('chrome_elf.dll.bak', 'chrome_elf.dll'),
    @('Spotify.dll.bak', 'Spotify.dll'),
    @('Spotify.bak', 'Spotify.exe'),
    @((Join-Path 'Apps' 'xpui.bak'), (Join-Path 'Apps' 'xpui.spa'))
  )
  $restored = 0
  $patched = Test-SpotxPatched
  $exeBak = Join-Path $SpotifyDir 'Spotify.bak'
  $stale = (Test-Path -LiteralPath $exeBak) -and
    [string][Diagnostics.FileVersionInfo]::GetVersionInfo($exeBak).FileVersion -ne (Get-SpotifyVersion)
  foreach ($p in $pairs) {
    $bak = Join-Path $SpotifyDir $p[0]
    $dst = Join-Path $SpotifyDir $p[1]
    if (-not (Test-Path -LiteralPath $bak)) { continue }
    $old = $stale
    if ($p[1] -notlike '*xpui.spa' -and (Get-AuthenticodeSignature -LiteralPath $bak -ErrorAction SilentlyContinue).Status -in 'HashMismatch', 'NotSigned') {
      $old = $true
    } elseif ($p[0] -like '*.dll.bak' -and (Test-Path -LiteralPath $dst)) {
      $old = [string][Diagnostics.FileVersionInfo]::GetVersionInfo($bak).FileVersion -ne [string][Diagnostics.FileVersionInfo]::GetVersionInfo($dst).FileVersion
    } elseif ($p[1] -like '*xpui.spa') {
      $old = -not $patched
    }
    if ($old) {
      Remove-Item -LiteralPath $bak -Force -ErrorAction SilentlyContinue
      continue
    }
    Remove-Item -LiteralPath $dst -Force -ErrorAction SilentlyContinue
    Move-Item -LiteralPath $bak -Destination $dst -Force
    $restored++
  }
  if ($stale) { return $restored }
  foreach ($f in Get-ChildItem -LiteralPath $SpotifyDir -Filter 'v8_context_snapshot*.bin' -File -ErrorAction SilentlyContinue) {
    if ($f.Name.StartsWith('V8_', [StringComparison]::Ordinal)) {
      $tmp = Join-Path $SpotifyDir ($f.Name + '.tmp')
      Move-Item -LiteralPath $f.FullName -Destination $tmp -Force
      Move-Item -LiteralPath $tmp -Destination (Join-Path $SpotifyDir ('v' + $f.Name.Substring(1))) -Force
      $restored++
    }
  }
  if ((Test-SpotxPatched) -and (Restore-Original)) { $restored++ }
  $restored
}

# Smart App Control only opens signed programs, and SpotX leaves Spotify unsigned.
function Test-SmartAppControl {
  $p = Get-ItemProperty -LiteralPath 'HKLM:\SYSTEM\CurrentControlSet\Control\CI\Policy' -ErrorAction SilentlyContinue
  $null -ne $p -and $p.VerifiedAndReputablePolicyState -eq 1
}

function Test-MaxBlocked($state) { $state.mode -eq 'max' -and (Test-SmartAppControl) }

function Set-Mode($state, $mode, [switch]$Unattended) {
  if (-not (Test-Path -LiteralPath $SpotifyExe)) { throw 'Spotify is not installed.' }
  if ($mode -eq 'max' -and (Test-SmartAppControl)) {
    if ($state.mode -ne 'max') { throw 'Windows Smart App Control is on, and it will not open a Spotify that SpotX has changed. Nothing was changed. Use Standard instead.' }
    Say 'Windows Smart App Control is on and blocks the Spotify that SpotX changed, so this PC now uses Standard.' 'Yellow'
    $mode = 'standard'
  }
  if ($mode -eq 'max') {
    try { $spotx = Get-SpotxScript } catch {
      if ($script:SpotxBlocked) {
        $state.spotxBlocked = $true
        Save-State $state
        if (-not $Unattended) { Say 'Spotify was not changed. Standard works without SpotX.' 'Yellow' }
      }
      throw
    }
    $script:SpotxTemp = $spotx.Dir
  }
  Stop-Spotify
  $wasApplied = Test-Applied
  if ($wasApplied) {
    if ((Invoke-SpxRestore) -ne 0) { throw 'Spicetify could not put Spotify back to its backup.' }
  }
  if ($mode -ne 'max' -and $state.mode -eq 'max') {
    if (Restore-SpotX) { Say 'Took SpotX back out of Spotify.' 'Cyan' }
    if (Test-SpotxPatched) { throw 'Spotify still has SpotX in it and its original files are gone. Press S on the main menu to reinstall Spotify, then try again.' }
  } elseif ($mode -ne 'max' -and (Test-SpotxPatched)) {
    Say 'Spotify already has a SpotX patch that this installer did not add. It was left in place.' 'Yellow'
  }
  switch ($mode) {
    'standard' {
      Set-CliDefaults
      Ensure-Backup
      Install-Extension
      $n = Set-Patches
      Say "Adfree extension added, $n Spicetify patches matched this Spotify." 'Cyan'
    }
    'max' {
      if (Test-SpotxPatched) { $null = Restore-SpotX }
      if (Test-SpotxPatched) {
        throw 'Spotify still has an old SpotX patch in it and its original files are gone. Press S on the main menu to reinstall Spotify, then try again.'
      }
      if ((Test-Damaged (Join-Path $SpotifyDir 'Spotify.dll')) -or (Test-Damaged $SpotifyExe) -or (Test-Damaged (Join-Path $SpotifyDir 'chrome_elf.dll'))) {
        throw 'Some Spotify program files are damaged, so SpotX was not run on them. Press S on the main menu to reinstall Spotify, then try again.'
      }
      Remove-StrayXpuiFolder
      Save-Original
      Invoke-SpotX $state $spotx -Unattended:$Unattended
      Set-CliDefaults
      Ensure-Backup
      Install-Extension
      $null = Set-Patches -Remove
      Say 'SpotX patched Spotify, and the Adfree extension was added on top.' 'Cyan'
    }
    'off' {
      Remove-Extension
      $null = Set-Patches -Remove
      if ($wasApplied) { $null = Invoke-Spx -n backup }
    }
  }
  $state.mode = $mode
  $state.spotifyVersion = Get-SpotifyVersion
  $state.pendingApply = $false
  Save-State $state
  if ($mode -eq 'off' -and -not $wasApplied) { return 0 }
  $applyArgs = @('apply')
  if ($NoStart) { $applyArgs = @('-n', 'apply') }
  $rc = Invoke-Spx @applyArgs
  if ($rc -ne 0) {
    $state.pendingApply = $true
    Save-State $state
    throw "Spicetify apply failed with exit code $rc."
  }
  0
}

function Update-Layer($state, [switch]$Rebackup, [switch]$WithPatches) {
  if (-not (Test-Path -LiteralPath $SpxExe) -or -not (Test-Path -LiteralPath $SpotifyExe)) { return }
  $applied = Test-Applied
  Set-CliDefaults
  if ($Rebackup -or -not $applied) {
    if ($applied -and (Invoke-SpxRestore) -ne 0) { throw 'Spicetify could not put Spotify back to its backup.' }
    if (-not (Test-Path -LiteralPath $Spa)) { throw 'Spotify''s xpui.spa is missing. Reinstall Spotify with S on the main menu.' }
    if ((Invoke-Spx -n backup) -ne 0) { throw 'Spicetify could not back up Spotify.' }
  }
  if ($state.mode -ne 'off') { Install-Extension }
  if ($state.mode -eq 'standard' -or $WithPatches) { $null = Set-Patches }
  $rc = Invoke-Spx -n apply
  if ($rc -ne 0) { throw "Spicetify apply failed with exit code $rc." }
  if (-not (Test-MaxOutdated $state)) { $state.spotifyVersion = Get-SpotifyVersion }
  $state.pendingApply = $false
}

function Test-MaxOutdated($state) { $state.mode -eq 'max' -and (Get-SpotifyVersion) -ne [string]$state.spotifyVersion }

# Ad blocking or Spicetify is missing from Spotify, so it can't wait for the next opening.
function Test-MustRepair($state) {
  (Test-Path -LiteralPath $SpxExe) -and $state.mode -in 'standard', 'max' -and ((Get-SpotifyVersion) -ne [string]$state.spotifyVersion -or (Test-MaxBlocked $state) -or -not (Test-Applied))
}

function Get-LaunchFlags {
  if (-not (Test-Path -LiteralPath $SpxIni)) { return @() }
  $m = [regex]::Match([IO.File]::ReadAllText($SpxIni), '(?m)^\s*spotify_launch_flags\s*=\s*(.*?)\s*$')
  if (-not $m.Success) { return @() }
  @($m.Groups[1].Value -split '\|' | Where-Object { $_.Trim() } | ForEach-Object { $_.Trim() })
}

# Sets a mode without opening Spotify, then puts the caller's own -NoStart choice back.
function Set-ModeClosed($state, $mode) {
  $was = $script:NoStart
  $script:NoStart = $true
  try { $null = Set-Mode $state $mode -Unattended }
  finally { $script:NoStart = $was }
}

# Puts SpotX in again after SpotX or Spotify changed. If that fails, Spotify keeps Adfree and the next check tries again.
# After an antivirus block only the user's own "Check and update now" or picking Max tries again.
function Update-Spotx($state) {
  try {
    if ($state.spotxBlocked -and $Action -ne 'update' -and -not (Test-MaxBlocked $state)) { throw $AntivirusText }
    Set-ModeClosed $state 'max'
    return $true
  } catch {
    Say "Could not update SpotX: $($_.Exception.Message)" 'Yellow'
  }
  $state.latestSpotx = ''
  if ($script:SpotxBlocked) { $state.spotxBlocked = $true }
  if ($state.spotxBlocked) { Say 'It is left alone until you pick Max or "Check and update now" in the installer.' 'Yellow' }
  Save-State $state
  # A layer that is already on a new Spotify was put there without SpotX.
  $lost = if (Test-Applied) { Test-MaxOutdated $state } else { -not (Test-SpotxPatched) }
  if ($lost -or -not (Test-Applied) -or $state.pendingApply) {
    Stop-Spotify
    if ($lost) {
      $null = Restore-SpotX
      $state.spotxId = ''
    }
    Update-Layer $state -WithPatches:$lost
    # This is as good as it gets for this Spotify, so the next opening doesn't do it all again.
    if ($state.spotxBlocked) { $state.spotifyVersion = Get-SpotifyVersion }
    Save-State $state
  }
  $false
}

function Start-Spotify([switch]$Minimized) {
  if ($NoStart -or -not (Test-Path -LiteralPath $SpotifyExe)) { return }
  $a = @(Get-LaunchFlags)
  if ($Autostart -or $Minimized) { $a += @('--autostart', '--minimized') }
  if ($a.Count) { Start-Process -FilePath $SpotifyExe -WorkingDirectory $SpotifyDir -ArgumentList $a }
  else { Start-Process -FilePath $SpotifyExe -WorkingDirectory $SpotifyDir }
}

# The Ad-free shortcut starts PowerShell, so on its own Windows gives Spotify's window a second taskbar icon.
# The shortcuts and the window share an app ID of their own, which joins them. Spotify's own ID would hide one of the two Start menu entries.
function Add-AppIdType {
  if ('SpicetifyInstaller.AppId' -as [type]) { return }
  Add-Type -ErrorAction Stop -TypeDefinition @'
using System;
using System.Runtime.InteropServices;
using System.Text;
namespace SpicetifyInstaller {
  public static class AppId {
    [StructLayout(LayoutKind.Sequential, Pack = 4)] public struct Key { public Guid Format; public uint Id; }
    [StructLayout(LayoutKind.Sequential)] public struct Value { public ushort Type; public ushort A, B, C; public IntPtr Text; public IntPtr Rest; }
    [ComImport, Guid("886D8EEB-8CF2-4446-8D02-CDBA1DBDCF99"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
    public interface IPropertyStore {
      void GetCount(out uint count);
      void GetAt(uint index, out Key key);
      void GetValue(ref Key key, out Value value);
      void SetValue(ref Key key, ref Value value);
      void Commit();
    }
    delegate bool Callback(IntPtr h, IntPtr l);
    [DllImport("user32.dll")] static extern bool EnumWindows(Callback c, IntPtr l);
    [DllImport("user32.dll")] static extern uint GetWindowThreadProcessId(IntPtr h, out uint id);
    [DllImport("user32.dll")] static extern bool IsWindowVisible(IntPtr h);
    [DllImport("user32.dll", CharSet = CharSet.Unicode)] static extern int GetClassName(IntPtr h, StringBuilder s, int n);
    [DllImport("ole32.dll")] static extern int PropVariantClear(ref Value value);
    [DllImport("shell32.dll", PreserveSig = false)] static extern void SHGetPropertyStoreForWindow(IntPtr h, ref Guid iid, out IPropertyStore store);
    [DllImport("shell32.dll", CharSet = CharSet.Unicode, PreserveSig = false)]
    static extern void SHGetPropertyStoreFromParsingName(string path, IntPtr context, uint flags, ref Guid iid, out IPropertyStore store);
    [DllImport("shell32.dll", CharSet = CharSet.Unicode)] static extern void SHChangeNotify(int what, uint flags, string path, IntPtr extra);

    static bool Write(IPropertyStore store, string id) {
      Key key = new Key();
      key.Format = new Guid("9F4C2855-9F79-4B39-A8D0-E1D42DE1D5F3");
      key.Id = 5;
      Value value;
      store.GetValue(ref key, out value);
      bool same = value.Type == 31 && Marshal.PtrToStringUni(value.Text) == id;
      PropVariantClear(ref value);
      if (same) return false;
      value = new Value();
      value.Type = 31;
      value.Text = Marshal.StringToCoTaskMemUni(id);
      try {
        store.SetValue(ref key, ref value);
        store.Commit();
        return true;
      } finally { PropVariantClear(ref value); }
    }

    public static void SetFile(string path, string id) {
      Guid iid = typeof(IPropertyStore).GUID;
      IPropertyStore store;
      SHGetPropertyStoreFromParsingName(path, IntPtr.Zero, 2, ref iid, out store);
      bool changed;
      try { changed = Write(store, id); } finally { Marshal.ReleaseComObject(store); }
      if (changed) SHChangeNotify(0x2000, 0x1005, path, IntPtr.Zero);
    }

    // True once a window the user can see has the ID.
    public static bool SetWindows(int[] processes, string id) {
      bool seen = false;
      EnumWindows((h, l) => {
        uint owner;
        GetWindowThreadProcessId(h, out owner);
        if (Array.IndexOf(processes, (int)owner) < 0) return true;
        StringBuilder name = new StringBuilder(64);
        GetClassName(h, name, name.Capacity);
        if (!name.ToString().StartsWith("Chrome_WidgetWin")) return true;
        try {
          Guid iid = typeof(IPropertyStore).GUID;
          IPropertyStore store;
          SHGetPropertyStoreForWindow(h, ref iid, out store);
          try { Write(store, id); } finally { Marshal.ReleaseComObject(store); }
          if (IsWindowVisible(h)) seen = true;
        } catch { }
        return true;
      }, IntPtr.Zero);
      return seen;
    }
  }
}
'@
}

# Pins are left alone: the taskbar only reads them when they are made, and a changed one loses its picture.
function Set-ShortcutId {
  $found = @(
    Get-ChildItem -LiteralPath ([Environment]::GetFolderPath('Programs')) -Filter 'Spotify (Ad-free).lnk' -Recurse -ErrorAction SilentlyContinue
    Get-ChildItem -LiteralPath ([Environment]::GetFolderPath('Desktop')) -Filter 'Spotify (Ad-free).lnk' -Recurse -Depth 1 -ErrorAction SilentlyContinue
  )
  foreach ($f in $found) {
    try {
      Add-AppIdType
      [SpicetifyInstaller.AppId]::SetFile($f.FullName, $AppId)
    } catch { Write-Log "Could not set the taskbar ID of $($f.FullName): $($_.Exception.Message)" }
  }
}

function Join-TaskbarIcon {
  if ($NoStart -or $Autostart -or $env:SPX_NO_WINDOW) { return }
  try {
    Set-ShortcutId
    Add-AppIdType
    $wait = [Diagnostics.Stopwatch]::StartNew()
    while ($wait.Elapsed.TotalSeconds -lt $WindowSeconds) {
      $ids = @(Get-Process -Name Spotify -ErrorAction SilentlyContinue | ForEach-Object { $_.Id })
      if ($ids.Count) { if ([SpicetifyInstaller.AppId]::SetWindows([int[]]$ids, $AppId)) { return } }
      elseif ($wait.Elapsed.TotalSeconds -gt 5) { return }
      Start-Sleep -Milliseconds 100
    }
  } catch { Write-Log "Could not join Spotify's taskbar icons: $($_.Exception.Message)" }
}

function Show-Console {
  if ($Autostart -or $env:SPX_NO_WINDOW) { return }
  try { $Host.UI.RawUI.WindowTitle = 'Spotify - getting ready' } catch { }
  try {
    Add-Type -Name ConsoleWindow -Namespace SpicetifyInstaller -MemberDefinition '[DllImport("kernel32.dll")] public static extern IntPtr GetConsoleWindow(); [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h, int n);' -ErrorAction Stop
    [void][SpicetifyInstaller.ConsoleWindow]::ShowWindow([SpicetifyInstaller.ConsoleWindow]::GetConsoleWindow(), 9)
  } catch { }
}

function Test-Newer($latest, $have) {
  try { [version]([string]$latest) -gt [version]([string]$have) } catch { $false }
}

function Test-Skipped($name, $ver) { ('|' + [string]$script:State.skip + '|') -like "*|$($name):$ver|*" }

function Add-Skip($state, $name, $ver) {
  $items = @(([string]$state.skip -split '\|') | Where-Object { $_ -and $_ -notlike "$($name):*" })
  $items += "$($name):$ver"
  $state.skip = $items -join '|'
}

function Get-Arch {
  $a = if ($env:PROCESSOR_ARCHITEW6432) { $env:PROCESSOR_ARCHITEW6432 } else { $env:PROCESSOR_ARCHITECTURE }
  switch ($a) { 'ARM64' { 'arm64' } 'x86' { 'x32' } default { 'x64' } }
}

function Get-SpxVersion {
  if (-not (Test-Path -LiteralPath $SpxExe)) { return '' }
  try {
    $m = [regex]::Match([string](& $SpxExe -v 2>$null), '\d+(\.\d+)+')
    if ($m.Success) { return $m.Value }
  } catch { }
  ''
}

function Get-MarketVersion($dir = $MarketDir) {
  $js = Join-Path $dir 'extension.js'
  if (-not (Test-Path -LiteralPath $js)) { return '' }
  $t = [IO.File]::ReadAllText($js)
  $m = [regex]::Match($t, 'Marketplace v(\d+(\.\d+)+)')
  if (-not $m.Success) { $m = [regex]::Match($t, 'version:"(\d+(\.\d+)+)"') }
  if ($m.Success) { return $m.Groups[1].Value }
  ''
}

function Get-LatestRelease($repo) {
  if ($env:SPX_RELEASE_API) { $api = "$env:SPX_RELEASE_API/$($repo -replace '/', '-').json" } else { $api = "https://api.github.com/repos/$repo/releases/latest" }
  try {
    $r = Invoke-RestMethod -UseBasicParsing -TimeoutSec 15 -UserAgent $UserAgent -Headers @{ Accept = 'application/vnd.github+json' } -Uri $api
    $assets = @(foreach ($x in $r.assets) { [pscustomobject]@{ Name = [string]$x.name; Url = [string]$x.browser_download_url; Size = [long]$x.size; Digest = [string]$x.digest } })
    return [pscustomobject]@{ Tag = ([string]$r.tag_name -replace '^v', ''); RawTag = [string]$r.tag_name; Assets = $assets }
  } catch {
    Write-Log "GitHub API for $repo failed: $($_.Exception.Message)"
  }
  if ($env:SPX_RELEASE_API) { return $null }
  $resp = $null
  try {
    $req = [Net.HttpWebRequest]::Create("https://github.com/$repo/releases/latest")
    $req.AllowAutoRedirect = $false
    $req.Timeout = 15000
    $req.UserAgent = $UserAgent
    $resp = $req.GetResponse()
    $loc = [string]$resp.Headers['Location']
    if ($loc -match '/releases/tag/(v?([0-9][\w.\-]*))$') {
      return [pscustomobject]@{ Tag = $matches[2]; RawTag = $matches[1]; Assets = $null }
    }
  } catch {
    Write-Log "GitHub release page for $repo failed: $($_.Exception.Message)"
  } finally { if ($resp) { $resp.Close() } }
  $null
}

function Get-ReleaseAsset($repo, $rel, $name) {
  $prefix = "https://github.com/$repo/releases/download/"
  if ($rel.Assets) {
    $a = $rel.Assets | Where-Object { $_.Name -eq $name } | Select-Object -First 1
    if (-not $a) { throw "$repo $($rel.Tag) has no file named $name." }
    if (-not $env:SPX_RELEASE_API -and -not $a.Url.StartsWith($prefix, [StringComparison]::Ordinal)) { throw "$repo $($rel.Tag) points its download somewhere else." }
    return $a
  }
  [pscustomobject]@{ Name = $name; Url = "$prefix$($rel.RawTag)/$name"; Size = 0; Digest = '' }
}

function Save-Verified($asset, $path) {
  $part = $path + '.part'
  Remove-Item -LiteralPath $part -Force -ErrorAction SilentlyContinue
  Invoke-WebRequest -UseBasicParsing -TimeoutSec 300 -UserAgent $UserAgent -Uri $asset.Url -OutFile $part
  $len = (Get-Item -LiteralPath $part).Length
  if ($asset.Size -gt 0 -and $len -ne $asset.Size) { Remove-Item -LiteralPath $part -Force; throw "$($asset.Name) downloaded with the wrong size." }
  if ($asset.Digest -match '^sha256:([0-9a-fA-F]{64})$') {
    $want = $matches[1]
    $have = (Get-FileHash -LiteralPath $part -Algorithm SHA256).Hash
    if ($have -ne $want.ToUpperInvariant()) { Remove-Item -LiteralPath $part -Force; throw "$($asset.Name) failed its SHA-256 check." }
  }
  Move-Item -LiteralPath $part -Destination $path -Force
}

function Expand-Zip($zip, $dest) {
  Add-Type -AssemblyName System.IO.Compression.FileSystem
  if (Test-Path -LiteralPath $dest) { Remove-Item -LiteralPath $dest -Recurse -Force }
  New-Item -ItemType Directory -Path $dest -Force | Out-Null
  $full = [IO.Path]::GetFullPath($dest).TrimEnd('\', '/') + [IO.Path]::DirectorySeparatorChar
  $z = [IO.Compression.ZipFile]::OpenRead($zip)
  try {
    foreach ($e in $z.Entries) {
      $target = [IO.Path]::GetFullPath((Join-Path $dest $e.FullName))
      if (-not $target.StartsWith($full, [StringComparison]::OrdinalIgnoreCase)) { throw 'The download has a file that points outside its folder.' }
      if ($e.FullName.EndsWith('/') -or $e.FullName.EndsWith('\')) { New-Item -ItemType Directory -Path $target -Force | Out-Null; continue }
      New-Item -ItemType Directory -Path (Split-Path -Parent $target) -Force | Out-Null
      [IO.Compression.ZipFileExtensions]::ExtractToFile($e, $target, $true)
    }
  } finally { $z.Dispose() }
}

function New-StageTemp($name) {
  $tmp = Join-Path $StageDir ($name + '.' + [guid]::NewGuid().ToString('N') + '.tmp')
  New-Item -ItemType Directory -Path $tmp -Force | Out-Null
  $tmp
}

function Publish-Stage($name, $tmp) {
  $dst = Join-Path $StageDir $name
  if (-not (Enter-Lock 120)) { throw 'Another Spicetify Installer task is busy.' }
  try {
    if (Test-Path -LiteralPath $dst) { Remove-Item -LiteralPath $dst -Recurse -Force }
    Move-Item -LiteralPath $tmp -Destination $dst
  } finally { Exit-Lock }
}

function Get-StagedVersion($name) {
  $f = [IO.Path]::Combine($StageDir, $name, 'version.txt')
  if (Test-Path -LiteralPath $f) { return ([IO.File]::ReadAllText($f)).Trim() }
  ''
}

function Get-Staged {
  @(foreach ($n in 'cli', 'marketplace', 'installer') { if (Get-StagedVersion $n) { $n } })
}

function Save-StageCli($rel) {
  $tmp = New-StageTemp 'cli'
  try {
    $asset = Get-ReleaseAsset 'spicetify/cli' $rel ("spicetify-$($rel.Tag)-windows-$(Get-Arch).zip")
    $zip = Join-Path $tmp 'package.zip'
    Save-Verified $asset $zip
    Expand-Zip $zip (Join-Path $tmp 'files')
    Remove-Item -LiteralPath $zip -Force
    if (-not (Test-Path -LiteralPath ([IO.Path]::Combine($tmp, 'files', 'spicetify.exe')))) { throw 'The Spicetify download has no spicetify.exe in it.' }
    [IO.File]::WriteAllText((Join-Path $tmp 'version.txt'), $rel.Tag)
    Publish-Stage 'cli' $tmp
  } finally { if (Test-Path -LiteralPath $tmp) { Remove-Item -LiteralPath $tmp -Recurse -Force -ErrorAction SilentlyContinue } }
}

function Save-StageMarket($rel) {
  $tmp = New-StageTemp 'marketplace'
  try {
    $asset = Get-ReleaseAsset 'spicetify/marketplace' $rel 'marketplace.zip'
    $zip = Join-Path $tmp 'package.zip'
    Save-Verified $asset $zip
    $x = Join-Path $tmp 'x'
    Expand-Zip $zip $x
    $js = Get-ChildItem -LiteralPath $x -Filter 'extension.js' -File -Recurse | Where-Object { Test-Path -LiteralPath (Join-Path $_.DirectoryName 'index.js') } | Select-Object -First 1
    if (-not $js) { throw 'The Marketplace download is missing its files.' }
    Move-Item -LiteralPath $js.DirectoryName -Destination (Join-Path $tmp 'files')
    Remove-Item -LiteralPath $x, $zip -Recurse -Force -ErrorAction SilentlyContinue
    $v = Get-MarketVersion (Join-Path $tmp 'files')
    if ($v -and $v -ne $rel.Tag) { throw "The Marketplace download says it is v$v, not v$($rel.Tag)." }
    [IO.File]::WriteAllText((Join-Path $tmp 'version.txt'), $rel.Tag)
    Publish-Stage 'marketplace' $tmp
  } finally { if (Test-Path -LiteralPath $tmp) { Remove-Item -LiteralPath $tmp -Recurse -Force -ErrorAction SilentlyContinue } }
}

function Get-KeyPath {
  foreach ($p in @((Join-Path $Base 'update-key.xml'), (Join-Path $PSScriptRoot 'update-key.xml'))) { if (Test-Path -LiteralPath $p) { return $p } }
  ''
}

function Test-Signature([byte[]]$data, [string]$sig) {
  $key = Get-KeyPath
  if (-not $key -or -not $sig) { return $false }
  $rsa = [Security.Cryptography.RSA]::Create()
  try {
    $rsa.FromXmlString([IO.File]::ReadAllText($key))
    $rsa.VerifyData($data, [Convert]::FromBase64String($sig), [Security.Cryptography.HashAlgorithmName]::SHA256, [Security.Cryptography.RSASignaturePadding]::Pkcs1)
  } catch { $false } finally { $rsa.Dispose() }
}

function Read-Embedded([string[]]$lines) {
  $files = @{}
  $name = $null
  $sb = $null
  foreach ($l in $lines) {
    if (-not $name -and $l -match '^#(PS|FILE):([\w.\-]+)$') {
      $name = $matches[2]
      if ($matches[1] -eq 'PS') { $name += '.ps1' }
      $sb = New-Object Text.StringBuilder
    } elseif ($name -and $l -eq '#END') {
      $files[$name] = $sb.ToString()
      $name = $null
    } elseif ($name) {
      [void]$sb.Append($l).Append("`r`n")
    }
  }
  $files
}

function Get-Manifest($state) {
  if (-not (Test-SafeUrl $state.updateUrl) -or -not (Get-KeyPath)) { return $null }
  $m = Invoke-RestMethod -UseBasicParsing -TimeoutSec 15 -UserAgent $UserAgent -Uri $state.updateUrl
  if (-not ($m.build -as [int]) -or -not (Test-SafeUrl $m.url) -or -not ([string]$m.sha256 -match '^[0-9a-fA-F]{64}$')) { throw 'The installer update notice is not in the right format.' }
  $m
}

function Save-StageInstaller($m) {
  $tmp = New-StageTemp 'installer'
  try {
    $bat = Join-Path $tmp 'Spicetify_Installer.bat'
    Invoke-WebRequest -UseBasicParsing -TimeoutSec 120 -UserAgent $UserAgent -Uri $m.url -OutFile $bat
    $bytes = [IO.File]::ReadAllBytes($bat)
    $sha = [Security.Cryptography.SHA256]::Create()
    try { $hash = [BitConverter]::ToString($sha.ComputeHash($bytes)) -replace '-', '' } finally { $sha.Dispose() }
    if ($hash -ne ([string]$m.sha256).ToUpperInvariant()) { throw 'The installer update failed its SHA-256 check.' }
    if (-not (Test-Signature $bytes ([string]$m.signature))) { throw 'The installer update is not signed with your update key.' }
    $lines = [IO.File]::ReadAllLines($bat)
    if (-not ($lines -contains "set SPX_BUILD=$([int]$m.build)")) { throw 'The installer update has a different build number inside it.' }
    $files = Read-Embedded $lines
    foreach ($f in 'engine.ps1', 'adfree.js', 'adfree-patch.ini') { if (-not $files.ContainsKey($f)) { throw "The installer update is missing $f." } }
    $errs = $null
    [void][Management.Automation.Language.Parser]::ParseInput($files['engine.ps1'], [ref]$null, [ref]$errs)
    if ($errs.Count) { throw 'The installer update has a broken engine script.' }
    [IO.File]::WriteAllText((Join-Path $tmp 'build.txt'), [string][int]$m.build)
    [IO.File]::WriteAllText((Join-Path $tmp 'version.txt'), ([string]$m.version -replace '[^\w.\-]', ''))
    Publish-Stage 'installer' $tmp
  } finally { if (Test-Path -LiteralPath $tmp) { Remove-Item -LiteralPath $tmp -Recurse -Force -ErrorAction SilentlyContinue } }
}

function Write-LatestCache($state) {
  $staged = @(foreach ($n in Get-Staged) {
      $label = switch ($n) { 'cli' { 'Spicetify' } 'marketplace' { 'Marketplace' } default { 'Installer' } }
      "$label v$(Get-StagedVersion $n)"
    }
    if (-not $state.spotxBlocked -and (Test-SpotxOutdated $state)) { 'SpotX' }) -join ', '
  $auto = if ($state.autoUpdate) { '1' } else { '0' }
  $blocked = if ($state.mode -eq 'max' -and $state.spotxBlocked) { '1' }
  $checked = ''
  try { if ($state.lastCheck) { $checked = '{0:yyyy-MM-dd HH:mm}' -f ([datetime]::Parse([string]$state.lastCheck, [Globalization.CultureInfo]::InvariantCulture).ToLocalTime()) } } catch { }
  $vals = [ordered]@{
    LATEST_SPX = $state.latestSpicetify; LATEST_MP = $state.latestMarketplace; LATEST_INST = $state.latestInstaller
    STAGED = $staged; AUTOUPD = $auto; LASTCHECK = $checked; SPOTXAV = $blocked
  }
  $sb = New-Object Text.StringBuilder
  foreach ($k in $vals.Keys) { [void]$sb.Append('set "V_' + $k + '=' + (([string]$vals[$k]) -replace '[^\w .,:+()-]', '') + '"' + "`r`n") }
  try { Write-Atomic (Join-Path $CacheDir 'latest.cmd') $sb.ToString() } catch { }
}

# -Only looks at just the named parts, for when the rest is known to be current or not answering.
function Invoke-Check($state, [switch]$Now, [switch]$StageAlways, [string[]]$Only) {
  if (-not $Now -and $state.lastCheck) {
    try {
      $last = [datetime]::Parse([string]$state.lastCheck, [Globalization.CultureInfo]::InvariantCulture).ToUniversalTime()
      if (((Get-Date).ToUniversalTime() - $last).TotalHours -lt $CheckHours) { return }
    } catch { }
  }
  $script:State = $state
  $stage = $StageAlways -or $state.autoUpdate
  $found = [ordered]@{}
  if ((-not $Only -or 'cli' -in $Only) -and (Test-Path -LiteralPath $SpxExe)) {
    try {
      $rel = Get-LatestRelease 'spicetify/cli'
      if ($rel) {
        $found.latestSpicetify = $rel.Tag
        if ($stage -and (Test-Newer $rel.Tag (Get-SpxVersion)) -and (Get-StagedVersion 'cli') -ne $rel.Tag -and -not (Test-Skipped 'cli' $rel.Tag)) {
          Say "Downloading Spicetify v$($rel.Tag)..." 'Cyan'
          Save-StageCli $rel
        }
      }
    } catch { Say "Spicetify update check failed: $($_.Exception.Message)" 'Yellow' }
  }
  if ((-not $Only -or 'marketplace' -in $Only) -and (Test-Path -LiteralPath $MarketDir)) {
    try {
      $rel = Get-LatestRelease 'spicetify/marketplace'
      if ($rel) {
        $found.latestMarketplace = $rel.Tag
        if ($stage -and (Test-Newer $rel.Tag (Get-MarketVersion)) -and (Get-StagedVersion 'marketplace') -ne $rel.Tag -and -not (Test-Skipped 'marketplace' $rel.Tag)) {
          Say "Downloading Marketplace v$($rel.Tag)..." 'Cyan'
          Save-StageMarket $rel
        }
      }
    } catch { Say "Marketplace update check failed: $($_.Exception.Message)" 'Yellow' }
  }
  try {
    $m = if (-not $Only -or 'installer' -in $Only) { Get-Manifest $state }
    if ($m) {
      $found.latestInstaller = [string]$m.version -replace '[^\w.\-]', ''
      $found.latestInstallerBuild = [int]$m.build
      if ($stage -and [int]$m.build -gt [int]$state.installerBuild -and -not (Test-Skipped 'installer' ([int]$m.build)) -and (Get-StagedVersion 'installer') -ne $found.latestInstaller) {
        Say "Downloading installer v$($found.latestInstaller)..." 'Cyan'
        Save-StageInstaller $m
      }
    }
  } catch { Say "Installer update check failed: $($_.Exception.Message)" 'Yellow' }
  if ($stage -and $state.mode -eq 'max' -and -not $state.spotxBlocked -and (-not $Only -or 'spotx' -in $Only)) {
    $id = Get-SpotxId
    if ($id) { $found.latestSpotx = $id }
  }
  if (Enter-Lock 60) {
    try {
      $fresh = Read-State
      foreach ($k in $found.Keys) { $fresh[$k] = $found[$k] }
      if (-not $Only) { $fresh.lastCheck = (Get-Date).ToUniversalTime().ToString('o') }
      Save-State $fresh
      foreach ($k in @($fresh.Keys)) { $state[$k] = $fresh[$k] }
    } finally { Exit-Lock }
  }
}

# Asks for all the latest versions at once, so opening Spotify waits about as long as the slowest answer and never longer than $OpenCheckSeconds.
function Get-OnlineVersions($state) {
  $urls = [ordered]@{}
  foreach ($x in @{ Key = 'cli'; Repo = 'spicetify/cli'; Path = $SpxExe }, @{ Key = 'marketplace'; Repo = 'spicetify/marketplace'; Path = $MarketDir }) {
    if (-not (Test-Path -LiteralPath $x.Path)) { continue }
    if ($env:SPX_RELEASE_API) { $urls[$x.Key] = "$env:SPX_RELEASE_API/$($x.Repo -replace '/', '-').json" } else { $urls[$x.Key] = "https://github.com/$($x.Repo)/releases/latest" }
  }
  if ((Test-SafeUrl $state.updateUrl) -and (Get-KeyPath)) { $urls.installer = [string]$state.updateUrl }
  if ($state.mode -eq 'max' -and -not $state.spotxBlocked) { for ($i = 0; $i -lt $SpotxParts.Count; $i++) { $urls["spotx$i"] = "$SpotxMain/$($SpotxParts[$i].Path)" } }
  $r = [pscustomobject]@{ Complete = $true; Cli = ''; Marketplace = ''; Build = 0; Version = ''; Spotx = '' }
  if (-not $urls.Count) { return $r }
  Add-Type -AssemblyName System.Net.Http
  [Net.ServicePointManager]::DefaultConnectionLimit = 10
  $follow = New-Object Net.Http.HttpClient
  $handler = New-Object Net.Http.HttpClientHandler
  $handler.AllowAutoRedirect = $false
  $stay = New-Object Net.Http.HttpClient $handler
  try {
    $tasks = [ordered]@{}
    foreach ($c in $follow, $stay) {
      $c.Timeout = [TimeSpan]::FromSeconds($OpenCheckSeconds)
      [void]$c.DefaultRequestHeaders.TryAddWithoutValidation('User-Agent', $UserAgent)
    }
    foreach ($k in $urls.Keys) {
      $c = if ($k -in 'cli', 'marketplace') { $stay } else { $follow }
      $tasks[$k] = $c.GetAsync([string]$urls[$k])
    }
    try { [void][Threading.Tasks.Task]::WaitAll([Threading.Tasks.Task[]]@($tasks.Values), $OpenCheckSeconds * 1000) } catch { }
    $ids = @()
    foreach ($k in $tasks.Keys) {
      try {
        $task = $tasks[$k]
        if ($task.Status -ne 'RanToCompletion') { throw 'no answer' }
        $resp = $task.Result
        if ($k -in 'cli', 'marketplace') {
          if ($env:SPX_RELEASE_API) { $tag = [string]($resp.Content.ReadAsStringAsync().Result | ConvertFrom-Json).tag_name }
          else { $tag = [regex]::Match([string]$resp.Headers.Location, '/releases/tag/([^/?#]+)$').Groups[1].Value }
          if ($tag -notmatch '^v?(\d[\w.\-]*)$') { throw "unexpected answer ($([int]$resp.StatusCode))" }
          if ($k -eq 'cli') { $r.Cli = $matches[1] } else { $r.Marketplace = $matches[1] }
          continue
        }
        if (-not $resp.IsSuccessStatusCode) { throw "answer $([int]$resp.StatusCode)" }
        $bytes = $resp.Content.ReadAsByteArrayAsync().Result
        if ($k -eq 'installer') {
          $m = [Text.Encoding]::UTF8.GetString($bytes).TrimStart([char]0xFEFF) | ConvertFrom-Json
          if (-not ($m.build -as [int])) { throw 'unexpected answer' }
          $r.Build = [int]$m.build
          $r.Version = [string]$m.version -replace '[^\w.\-]', ''
        } else {
          $ids += Get-SpotxPartId $bytes $SpotxParts[[int]$k.Substring(5)].Look
        }
      } catch {
        $r.Complete = $false
        Write-Log "Quick update check, $($k): $($_.Exception.Message)"
      }
    }
    if ($ids.Count -eq $SpotxParts.Count) { $r.Spotx = $ids -join '-' }
  } finally {
    $follow.Dispose()
    $stay.Dispose()
  }
  $r
}

function Get-WantedUpdates($state, $online) {
  $script:State = $state
  $w = @()
  if ($online.Cli -and (Test-Newer $online.Cli (Get-SpxVersion)) -and -not (Test-Skipped 'cli' $online.Cli)) { $w += "cli:$($online.Cli)" }
  if ($online.Marketplace -and (Test-Newer $online.Marketplace (Get-MarketVersion)) -and -not (Test-Skipped 'marketplace' $online.Marketplace)) { $w += "marketplace:$($online.Marketplace)" }
  if ($online.Build -gt [int]$state.installerBuild -and -not (Test-Skipped 'installer' $online.Build)) { $w += "installer:$($online.Build)" }
  if (-not $state.spotxBlocked -and $online.Spotx -and $online.Spotx -ne [string]$state.spotxId) { $w += "spotx:$($online.Spotx)" }
  $w
}

function Get-UnixTime { [long]([DateTime]::UtcNow - [DateTime]'1970-01-01').TotalSeconds }

# An update that didn't go in is left alone for a few hours, so a broken one can't slow down every opening of Spotify. Saved as "name:version@time|...".
function Get-Holds($state) {
  $holds = [ordered]@{}
  foreach ($item in [string]$state.heldUpdates -split '\|') {
    if ($item -match '^(.+)@(\d{1,12})$' -and [Math]::Abs((Get-UnixTime) - [long]$matches[2]) -lt $RetryHours * 3600) { $holds[$matches[1]] = $matches[2] }
  }
  $holds
}

function Save-OpenCheck($state, $online, [string[]]$Failed) {
  if (-not (Enter-Lock 5)) { return }
  try {
    $fresh = Read-State
    if ($online.Cli) { $fresh.latestSpicetify = $online.Cli }
    if ($online.Marketplace) { $fresh.latestMarketplace = $online.Marketplace }
    if ($online.Build) { $fresh.latestInstallerBuild = $online.Build; $fresh.latestInstaller = $online.Version }
    if ($online.Complete) { $fresh.lastCheck = (Get-Date).ToUniversalTime().ToString('o') }
    $holds = Get-Holds $fresh
    foreach ($item in $Failed) { if ($item) { $holds[$item] = Get-UnixTime } }
    $fresh.heldUpdates = @($holds.Keys | ForEach-Object { "$_@$($holds[$_])" }) -join '|'
    Save-State $fresh
    foreach ($k in @($fresh.Keys)) { $state[$k] = $fresh[$k] }
  } catch { Write-Log "Could not save the update check: $($_.Exception.Message)" } finally { Exit-Lock }
}

function Restore-Previous($name) {
  $prev = Join-Path $PrevDir $name
  if (-not (Test-Path -LiteralPath $prev)) { return $false }
  if ($name -eq 'cli') {
    Copy-Item -Path (Join-Path $prev '*') -Destination $SpxDir -Recurse -Force
  } elseif ($name -eq 'installer') {
    $undo = Join-Path $prev 'undo.txt'
    if (-not (Test-Path -LiteralPath $undo)) { return $false }
    $was, $new = [IO.File]::ReadAllText($undo).Trim() -split '\|'
    foreach ($n in $EngineFiles + 'build.txt') {
      $kept = Join-Path $prev $n
      $live = Join-Path $Base $n
      if (Test-Path -LiteralPath $kept) { Copy-Item -LiteralPath $kept -Destination $live -Force }
      elseif (Test-Path -LiteralPath $live) { Remove-Item -LiteralPath $live -Force }
    }
    Remove-Item -LiteralPath (Join-Path $InstDir "Spicetify_Installer-$new.bat") -Force -ErrorAction SilentlyContinue
    $script:State.installerBuild = [int]$was
  } else {
    if (Test-Path -LiteralPath $MarketDir) { Get-ChildItem -LiteralPath $MarketDir -Force | Remove-Item -Recurse -Force }
    else { New-Item -ItemType Directory -Path $MarketDir -Force | Out-Null }
    Copy-Item -Path (Join-Path $prev '*') -Destination $MarketDir -Recurse -Force
  }
  $label = switch ($name) { 'cli' { 'Spicetify' } 'installer' { 'installer files' } default { 'Marketplace' } }
  Say "Put the previous $label back." 'Yellow'
  $true
}

function Install-Staged($state) {
  $result = [pscustomobject]@{ Rebackup = $false; Layer = $false; Done = @(); Previous = @{} }
  $v = Get-StagedVersion 'cli'
  if ($v) {
    $src = [IO.Path]::Combine($StageDir, 'cli', 'files')
    try {
      if (Test-Path -LiteralPath $SpxExe) {
        Say "Updating Spicetify to v$v..." 'Cyan'
        $prev = Join-Path $PrevDir 'cli'
        if (Test-Path -LiteralPath $prev) { Remove-Item -LiteralPath $prev -Recurse -Force }
        New-Item -ItemType Directory -Path $prev -Force | Out-Null
        Copy-Item -Path (Join-Path $SpxDir '*') -Destination $prev -Recurse -Force
        $old = $SpxExe + '.old'
        Remove-Item -LiteralPath $old -Force -ErrorAction SilentlyContinue
        Move-Item -LiteralPath $SpxExe -Destination $old -Force
        try {
          Copy-Item -Path (Join-Path $src '*') -Destination $SpxDir -Recurse -Force
          if ((Get-SpxVersion) -ne $v) { throw "Spicetify v$v did not start." }
        } catch {
          $why = $_
          Remove-Item -LiteralPath $SpxExe -Force -ErrorAction SilentlyContinue
          if (-not (Test-Path -LiteralPath $SpxExe)) { Move-Item -LiteralPath $old -Destination $SpxExe -Force }
          try { $null = Restore-Previous 'cli' } catch { Write-Log "Could not put every Spicetify file back: $($_.Exception.Message)" }
          throw $why
        }
        Remove-Item -LiteralPath $old -Force -ErrorAction SilentlyContinue
        $result.Rebackup = $true
        $result.Done += "Spicetify v$v"
        $result.Previous['cli'] = $v
      }
    } catch {
      Say "Could not update Spicetify: $($_.Exception.Message)" 'Yellow'
      Add-Skip $state 'cli' $v
    }
    Remove-Item -LiteralPath (Join-Path $StageDir 'cli') -Recurse -Force -ErrorAction SilentlyContinue
  }
  $v = Get-StagedVersion 'marketplace'
  if ($v) {
    $src = [IO.Path]::Combine($StageDir, 'marketplace', 'files')
    try {
      if (Test-Path -LiteralPath $MarketDir) {
        Say "Updating Marketplace to v$v..." 'Cyan'
        $prev = Join-Path $PrevDir 'marketplace'
        if (Test-Path -LiteralPath $prev) { Remove-Item -LiteralPath $prev -Recurse -Force }
        New-Item -ItemType Directory -Path $PrevDir -Force | Out-Null
        Copy-Item -LiteralPath $MarketDir -Destination $prev -Recurse -Force
        Get-ChildItem -LiteralPath $MarketDir -Force | Remove-Item -Recurse -Force
        Copy-Item -Path (Join-Path $src '*') -Destination $MarketDir -Recurse -Force
        $result.Layer = $true
        $result.Done += "Marketplace v$v"
        $result.Previous['marketplace'] = $v
      }
    } catch {
      Say "Could not update Marketplace: $($_.Exception.Message)" 'Yellow'
      $null = Restore-Previous 'marketplace'
      Add-Skip $state 'marketplace' $v
    }
    Remove-Item -LiteralPath (Join-Path $StageDir 'marketplace') -Recurse -Force -ErrorAction SilentlyContinue
  }
  $v = Get-StagedVersion 'installer'
  if ($v) {
    $dir = Join-Path $StageDir 'installer'
    $build = 0
    $saved = $false
    try {
      $build = [int]([IO.File]::ReadAllText((Join-Path $dir 'build.txt')).Trim())
      if ($build -gt [int]$state.installerBuild) {
        Say "Updating the installer and Adfree to v$v..." 'Cyan'
        $bat = Join-Path $dir 'Spicetify_Installer.bat'
        $files = Read-Embedded ([IO.File]::ReadAllLines($bat))
        $prev = Join-Path $PrevDir 'installer'
        if (Test-Path -LiteralPath $prev) { Remove-Item -LiteralPath $prev -Recurse -Force }
        New-Item -ItemType Directory -Path $prev -Force | Out-Null
        foreach ($name in $EngineFiles + 'build.txt') {
          $live = Join-Path $Base $name
          if (Test-Path -LiteralPath $live) { Copy-Item -LiteralPath $live -Destination $prev -Force }
        }
        [IO.File]::WriteAllText((Join-Path $prev 'undo.txt'), "$([int]$state.installerBuild)|$build")
        $saved = $true
        foreach ($name in $EngineFiles) {
          if (-not $files.ContainsKey($name)) { continue }
          Write-Atomic (Join-Path $Base $name) $files[$name] -Bom:($name -like '*.ps1')
        }
        New-Item -ItemType Directory -Path $InstDir -Force | Out-Null
        Copy-Item -LiteralPath $bat -Destination (Join-Path $InstDir "Spicetify_Installer-$build.bat") -Force
        Get-ChildItem -LiteralPath $InstDir -Filter 'Spicetify_Installer-*.bat' | Sort-Object { [int]($_.BaseName -replace '\D', '') } -Descending | Select-Object -Skip 2 | Remove-Item -Force -ErrorAction SilentlyContinue
        $state.installerBuild = $build
        Write-Atomic (Join-Path $Base 'build.txt') ([string]$build)
        if ($state.mode -ne 'off') { $result.Layer = $true }
        $result.Done += "installer v$v"
        $result.Previous['installer'] = $build
      }
    } catch {
      Say "Could not update the installer: $($_.Exception.Message)" 'Yellow'
      if ($saved) { try { $null = Restore-Previous 'installer' } catch { Write-Log "Could not put every installer file back: $($_.Exception.Message)" } }
      Add-Skip $state 'installer' $build
    }
    Remove-Item -LiteralPath $dir -Recurse -Force -ErrorAction SilentlyContinue
  }
  $result
}

function Invoke-StagedUpdates($state) {
  $script:State = $state
  $r = Install-Staged $state
  if ($r.Rebackup -or $r.Layer -or $state.pendingApply) {
    try {
      Update-Layer $state -Rebackup:$r.Rebackup
    } catch {
      Say "Spicetify could not apply after the update: $($_.Exception.Message)" 'Yellow'
      $rolled = $false
      foreach ($n in @($r.Previous.Keys)) {
        if (Restore-Previous $n) {
          $rolled = $true
          Add-Skip $state $n $r.Previous[$n]
        }
      }
      if (-not $rolled) { Save-State $state; throw }
      Update-Layer $state -Rebackup
      $r.Done = @()
    }
  }
  Save-State $state
  if ($r.Done.Count) { Say ('Updated: ' + ($r.Done -join ', ')) 'Green' }
  $r
}

function Start-Background($state, [switch]$Now) {
  if ($env:SPX_NO_BACKGROUND) { return }
  $due = $true
  if ($state.lastCheck) {
    try { $due = ((Get-Date).ToUniversalTime() - [datetime]::Parse([string]$state.lastCheck, [Globalization.CultureInfo]::InvariantCulture).ToUniversalTime()).TotalHours -ge $CheckHours } catch { }
  }
  $watch = (Test-Path -LiteralPath $SpxExe) -and (Test-SpotifyUpdatePending)
  $mark = Join-Path $Base 'shortcuts.txt'
  $links = (Test-Path -LiteralPath $mark) -and ((Get-Date) - (Get-Item -LiteralPath $mark).LastWriteTime).TotalHours -ge $CheckHours
  if (-not ($watch -or $due -or $links -or $Now)) { return }
  $a = @('-NoProfile', '-NonInteractive', '-WindowStyle', 'Hidden', '-ExecutionPolicy', 'RemoteSigned', '-File', ('"' + $PSCommandPath + '"'), 'background')
  if ($watch) { $a += @('-Value', 'watch') } else { $a += @('-Value', 'links') }
  if ($Now) { $a += '-Force' }
  try { Start-Process -FilePath (Join-Path $PSHOME 'powershell.exe') -ArgumentList $a -WindowStyle Hidden } catch { Write-Log "Could not start the background check: $($_.Exception.Message)" }
}

function Repair-Shortcuts {
  $script = [IO.Path]::Combine($Base, 'app', 'shortcuts.ps1')
  $mark = Join-Path $Base 'shortcuts.txt'
  if (-not (Test-Path -LiteralPath $script) -or -not (Test-Path -LiteralPath $mark)) { return }
  $links = ([IO.File]::ReadAllText($mark)).Trim()
  if ($links -notin 'engine', 'adfree') { return }
  $env:SPX_TARGET = 'engine'
  if ($links -eq 'adfree') { $env:SPX_NO_NEW_LINK = '1' } else { $env:SPX_NO_NEW_LINK = $null }
  try { & $script *>&1 | ForEach-Object { Write-Log ([string]$_) } } catch { Write-Log "Shortcut check failed: $($_.Exception.Message)" }
}

function Watch-SpotifyUpdate($state) {
  $deadline = (Get-Date).AddMinutes($WatchMinutes)
  while ((Get-Date) -lt $deadline) {
    Start-Sleep -Seconds 5
    $v = Get-SpotifyVersion
    if (-not $v -or $v -eq $state.spotifyVersion) { continue }
    $stable = 0
    $until = (Get-Date).AddMinutes(3)
    while ($stable -lt 4 -and (Get-Date) -lt $until) {
      Start-Sleep -Seconds 5
      $now = Get-SpotifyVersion
      if ($now -eq $v) { $stable++ } else { $v = $now; $stable = 0 }
    }
    if (-not (Enter-Lock 600)) { return }
    try {
      $fresh = Read-State
      if ((Get-SpotifyVersion) -eq $fresh.spotifyVersion -and (Test-Applied)) { return }
      $wasRunning = Test-SpotifyRunning
      Write-Log "Spotify updated itself to $v while open; setting it up again."
      $was = $script:NoStart
      $script:NoStart = $true
      try {
        if ($fresh.mode -eq 'max') { $null = Update-Spotx $fresh }
        elseif ($fresh.mode -eq 'standard') { $null = Set-Mode $fresh 'standard' -Unattended }
        else { Stop-Spotify; Update-Layer $fresh -Rebackup; Save-State $fresh }
      } catch { Write-Log ('ERROR: ' + $_.Exception.Message) }
      finally { $script:NoStart = $was }
      if ($wasRunning -and -not (Test-SpotifyRunning)) { Start-Spotify; Join-TaskbarIcon }
    } finally { Exit-Lock }
    return
  }
}

try {
  New-Item -ItemType Directory -Path $Base -Force | Out-Null
  Limit-Log
  $state = Read-State
  $script:State = $state
  switch ($Action) {
    'status' {
      $o = [ordered]@{
        mode = $state.mode; spotxPatched = ((Test-SpotxPatched) -or (Test-Path -LiteralPath (Join-Path $SpotifyDir 'Spotify.dll.bak')))
        applied = (Test-Applied); spotifyVersion = (Get-SpotifyVersion); recorded = $state.spotifyVersion
        autoUpdate = [bool]$state.autoUpdate; lastCheck = $state.lastCheck; staged = @(Get-Staged)
      }
      $o | ConvertTo-Json -Compress
      exit 0
    }
    'prepare' {
      if (-not (Enter-Lock 600)) { throw 'Another Spicetify Installer task is busy.' }
      $state = Read-State
      $script:State = $state
      Set-CliDefaults
      $state.spotifyVersion = Get-SpotifyVersion
      Save-State $state
      exit 0
    }
    'autoupdate' {
      if ($Value -notin 'on', 'off') { throw 'Use -Value on or -Value off.' }
      if (-not (Enter-Lock 60)) { throw 'Another Spicetify Installer task is busy.' }
      $state = Read-State
      $script:State = $state
      $state.autoUpdate = $Value -eq 'on'
      Save-State $state
      exit 0
    }
    'check' {
      Invoke-Check $state -Now:$Force
      Write-LatestCache $state
      exit 0
    }
    'background' {
      Invoke-Check $state -Now:$Force
      if ($Value -eq 'watch') {
        Watch-SpotifyUpdate $state
        Repair-Shortcuts
      } elseif ($Value -eq 'links') {
        Repair-Shortcuts
      }
      exit 0
    }
    'update' {
      Say 'Checking for updates...' 'Cyan'
      Invoke-Check $state -Now -StageAlways
      $blocked = Test-MaxBlocked $state
      if (-not @(Get-Staged).Count -and -not $blocked -and -not (Test-SpotxOutdated $state)) {
        Say 'Everything is up to date.' 'Green'
        exit 0
      }
      if (-not (Enter-Lock 600)) { throw 'Another Spicetify Installer task is busy.' }
      $state = Read-State
      $blocked = Test-MaxBlocked $state
      if (-not @(Get-Staged).Count -and -not $blocked -and -not (Test-SpotxOutdated $state)) { exit 0 }
      $script:Closed = $true
      Stop-Spotify
      $r = Invoke-StagedUpdates $state
      $repaired = $false
      if ($blocked -or (Test-MaxOutdated $state) -or (Test-SpotxOutdated $state)) { $repaired = Update-Spotx $state }
      Start-Spotify
      Join-TaskbarIcon
      if (-not $r.Done.Count -and -not $repaired) { exit 1 }
      exit 0
    }
    'shortcuts' {
      Set-ShortcutId
      exit 0
    }
    'launch' {
      if ($Autostart -and (Test-SpotifyRunning)) { exit 0 }
      $hasSpx = Test-Path -LiteralPath $SpxExe
      $busy = Test-SpotifyBusy
      $online = $null
      $wanted = @()
      if ($hasSpx -and $state.autoUpdate -and -not $busy -and -not $Autostart -and -not $env:SPX_NO_OPEN_CHECK) {
        try {
          $online = Get-OnlineVersions $state
          $holds = Get-Holds $state
          $wanted = @(Get-WantedUpdates $state $online | Where-Object { -not $holds.Contains($_) })
          if ($wanted.Count) {
            Show-Console
            Say 'Found an update. Spotify opens as soon as it is in.' 'Cyan'
            Invoke-Check $state -Now -Only @($wanted | ForEach-Object { ($_ -split ':')[0] })
          } else {
            Save-OpenCheck $state $online
          }
        } catch { Write-Log "Update check at opening failed: $($_.Exception.Message)" }
      }
      $ver = Get-SpotifyVersion
      $changed = $ver -ne [string]$state.spotifyVersion
      $need = $Force -or @(Get-Staged).Count -gt 0 -or $state.pendingApply -or ($hasSpx -and ($changed -or -not (Test-Applied)))
      if ($hasSpx -and ((Test-MaxBlocked $state) -or (Test-SpotxOutdated $state))) { $need = $true }
      if (-not $need -and $hasSpx -and $state.mode -ne 'off' -and -not (Test-ExtensionCurrent)) { $need = $true }
      # Music may have started while the check ran.
      $busy = Test-SpotifyBusy
      if ($need -and $busy) { $need = Test-MustRepair $state }
      if ($need) {
        Show-Console
        Say 'Getting Spotify ready. This only happens after an update.' 'Cyan'
        if (Enter-Lock 600) {
          try {
            $state = Read-State
            $script:State = $state
            $busy = Test-SpotifyBusy
            if ($busy -and -not (Test-MustRepair $state)) {
              Say 'Spotify is in use, so the update waits for the next time you open it.' 'Yellow'
            } else {
              Stop-Spotify
              if ($state.mode -ne 'off' -and -not (Test-ExtensionCurrent)) { $state.pendingApply = $true }
              if (@(Get-Staged).Count) { $null = Invoke-StagedUpdates $state }
              $ver = Get-SpotifyVersion
              $changed = $ver -ne [string]$state.spotifyVersion
              if ($hasSpx -and (Test-Path -LiteralPath $SpotifyExe)) {
                if ($state.mode -eq 'max' -and ($Force -or $changed -or (Test-MaxBlocked $state) -or -not (Test-Applied) -or (Test-SpotxOutdated $state))) {
                  $null = Update-Spotx $state
                } elseif ($state.mode -eq 'standard' -and ($Force -or $changed -or -not (Test-Applied))) {
                  Set-ModeClosed $state 'standard'
                } elseif ($changed -or $state.pendingApply -or -not (Test-Applied)) {
                  Update-Layer $state -Rebackup:($changed -or -not (Test-Applied))
                  Save-State $state
                }
              }
            }
          } catch {
            Say ('ERROR: ' + $_.Exception.Message) 'Red'
          } finally { Exit-Lock }
        } else {
          Say 'Another setup is still running, so Spotify opens as it is.' 'Yellow'
        }
      }
      if ($wanted.Count -and -not $busy) {
        try { Save-OpenCheck $state $online @(Get-WantedUpdates (Read-State) $online | Where-Object { $_ -in $wanted }) } catch { Write-Log "Could not see what is still to update: $($_.Exception.Message)" }
      }
      Start-Spotify
      Start-Background $state -Now:($online -and -not $online.Complete)
      Join-TaskbarIcon
      exit 0
    }
    default {
      if (-not (Enter-Lock 600)) { throw 'Another Spicetify Installer task is busy.' }
      $state = Read-State
      $null = Set-Mode $state $Action
      exit 0
    }
  }
} catch {
  Say ('ERROR: ' + $_.Exception.Message) 'Red'
  if ($Action -eq 'launch' -or $script:Closed) { Start-Spotify }
  exit 1
} finally {
  if ($script:SpotxTemp) { Remove-Item -LiteralPath $script:SpotxTemp -Recurse -Force -ErrorAction SilentlyContinue }
  Exit-Lock
}
#END

#FILE:adfree.js
/*
 * Adfree, a Spicetify extension that turns off Spotify's ads.
 *
 * The way it blocks ads while Spotify runs is based on adblockify by rxri:
 *   https://github.com/rxri/spicetify-extensions
 *   Copyright (c) 2021-2023 CharlieS1103
 *   Copyright (c) 2024 ririxi
 * The list of ad switches comes from SpotX by amd64fox and contributors:
 *   https://github.com/SpotX-Official/SpotX
 *   Copyright (c) 2021-2026 amd64fox
 *
 * Both are under the MIT License:
 *
 * Permission is hereby granted, free of charge, to any person obtaining a copy
 * of this software and associated documentation files (the "Software"), to deal
 * in the Software without restriction, including without limitation the rights
 * to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
 * copies of the Software, and to permit persons to whom the Software is
 * furnished to do so, subject to the following conditions:
 *
 * The above copyright notice and this permission notice shall be included in all
 * copies or substantial portions of the Software.
 *
 * THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
 * IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
 * FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
 * AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
 * LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
 * OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
 * SOFTWARE.
 */
(async function adfree() {
  const NAME = "adfree";
  const VERSION = "1.0.0";
  const SETTINGS_KEY = "adfree:settings";
  const CACHE_KEY = "adfree:spotx-exp";
  const CACHE_TTL = 12 * 60 * 60 * 1000;
  const SOURCES = [
    "https://raw.githubusercontent.com/SpotX-Official/SpotX/main/patches/patches.json",
    "https://spotx-official.github.io/SpotX/patches/patches.json",
  ];
  const AD_EXP = /(^|[^a-z])ads?([^a-z]|$)|Ads|^Ad[A-Z]|Hpto|Sponsor|Leaderboard|Billboard|Upsell|Leavebehind|InAppMessaging|Survey|Gabito|betamax/;
  const FALLBACK = { "others": {
  "DisableExp": {
    "InAppMessaging": {"name":"enableInAppMessaging","version":{"fr":"1.1.59","to":""}},
    "ContentInformationMessage": {"name":"enableContentInformationMessage","version":{"fr":"1.1.78","to":"1.2.50"}},
    "PickShuffle": {"name":"enablePickAndShuffle","version":{"fr":"1.1.85","to":"1.2.42"}},
    "MusicLeavebehinds": {"name":"enableDesktopMusicLeavebehinds","version":{"fr":"1.2.10","to":"1.2.93"}},
    "HptoLocationRefactor": {"name":"enableHptoLocationRefactor","version":{"fr":"1.2.1","to":"1.2.20"}},
    "UserFraudSignals": {"name":"enableUserFraudSignals","version":{"fr":"1.2.10","to":"1.2.62"}},
    "UserFraudVerificationRequest": {"name":"enableUserFraudVerificationRequest","version":{"fr":"1.2.5","to":"1.2.62"}},
    "UserFraudVerification": {"name":"enableUserFraudVerification","version":{"fr":"1.2.3","to":"1.2.62"}},
    "UserFraudCspViolation": {"name":"enableUserFraudCspViolation","version":{"fr":"1.2.17","to":"1.2.62"}},
    "EsperantoMigration": {"name":"enableEsperantoMigration","version":{"fr":"1.2.6","to":"1.2.50"}},
    "RightSidebarMerchFallback": {"name":"enableRightSidebarMerchFallback","version":{"fr":"1.2.5","to":"1.2.11"}},
    "ReportAudiobooks": {"name":"enableReportAudiobooks","version":{"fr":"1.1.97","to":"1.2.50"}},
    "ReportPodcastShows": {"name":"enableReportPodcastShows","version":{"fr":"1.2.12","to":""}},
    "ReportPodcastEpisodes": {"name":"enableReportPodcastEpisodes","version":{"fr":"1.2.12","to":""}},
    "ReportAudiobookChapters": {"name":"enableReportAudiobookChapters","version":{"fr":"1.2.12","to":"1.2.50"}},
    "Dsa": {"name":"enableDsa","version":{"fr":"1.2.12","to":"1.2.19"}},
    "Dsa2": {"name":"enableDsaAds","version":{"fr":"1.2.20","to":"1.2.52"}},
    "Dsa3": {"name":"enableDSASetting","version":{"fr":"1.2.20","to":""}},
    "NewAdsNpv": {"name":"enableNewAdsNpv","version":{"fr":"1.2.18","to":"1.2.50"}},
    "NewAdsNpvVideoTakeover": {"name":"enableNewAdsNpvVideoTakeover","version":{"fr":"1.2.18","to":"1.2.50"}},
    "NewAdsNpvColorExtraction": {"name":"enableNewAdsNpvColorExtraction","version":{"fr":"1.2.18","to":"1.2.50"}},
    "AudiobookAdExclusivity": {"name":"enableAudiobookAdExclusivity","version":{"fr":"1.2.19","to":"1.2.84"}},
    "NewAdsNpvNewVideoTakeoverSlot": {"name":"enableNewAdsNpvNewVideoTakeoverSlot","version":{"fr":"1.2.22","to":"1.2.50"}},
    "FraudLoadSignals": {"name":"enableFraudLoadSignals","version":{"fr":"1.2.22","to":"1.2.62"}},
    "GabitoAdEvent": {"name":"enableGabitoAdEvent","version":{"fr":"1.1.93","to":"1.2.25"}},
    "YourListeningUpsell": {"name":"enableYourListeningUpsell","version":{"fr":"1.2.25","to":"1.2.63"}},
    "podcast-ads": {"name":"podcastads-ads_npb","version":{"fr":"1.1.67","to":"1.2.50"}},
    "podcast-episode": {"name":"podcastaudioplus-episode_entity","version":{"fr":"1.1.67","to":"1.2.50"}},
    "podcast-show_page": {"name":"podcastaudioplus-show_page","version":{"fr":"1.1.77","to":"1.2.50"}},
    "betamaxAutoSeekToAdPosition": {"name":"AutoSeekToAdPosition","version":{"fr":"1.2.26","to":""}},
    "PodcastSponsoredContent": {"name":"enablePodcastSponsoredContent","version":{"fr":"1.2.26","to":"1.2.50"}},
    "HomeAds": {"name":"enableHomeAds","version":{"fr":"1.2.31","to":"1.2.84"}},
    "LearningHomeCard": {"name":"enableLearningHomeCard","version":{"fr":"1.2.31","to":"1.2.40"}},
    "BillboardEsperantoMigration": {"name":"enableBillboardEsperantoMigration","version":{"fr":"1.2.32","to":"1.2.52"}},
    "LeaderboardEsperantoMigration": {"name":"enableEsperantoMigrationLeaderboard","version":{"fr":"1.2.32","to":"1.2.90"}},
    "SponsoredPlaylistEsperantoMigration": {"name":"enableSponsoredPlaylistEsperantoMigration","version":{"fr":"1.2.32","to":"1.2.50"}},
    "PipImpressionLogging": {"name":"enablePipImpressionLogging","version":{"fr":"1.2.32","to":"1.2.78"}},
    "SwitchingBetweenHomeAdsAndHpto": {"name":"allowSwitchingBetweenHomeAdsAndHpto","version":{"fr":"1.2.34","to":"1.2.94"}},
    "LimitedAdsLabelsOnPlaylistCards": {"name":"enableLimitedAdsLabelsOnPlaylistCards","version":{"fr":"1.2.86","to":""}},
    "LimitedAdsLabelsOnSearch": {"name":"enableLimitedAdsLabelsOnSearch","version":{"fr":"1.2.86","to":""}},
    "AdFeedbackMilestone1": {"name":"enable_ad_feedback_milestone_1","version":{"fr":"1.2.86","to":""}},
    "LeaderboardCrossOriginIframe": {"name":"enableLeaderboardCrossOriginIframe","version":{"fr":"1.2.86","to":"1.2.90"}},
    "LyricsUpsell": {"name":"enableLyricsUpsell","version":{"fr":"1.2.36","to":""}},
    "ArtistNPVImpressionsLogging": {"name":"enableArtistNPVImpressions","version":{"fr":"1.2.37","to":"1.2.50"}},
    "SpotlightImpressionLogging": {"name":"enableSpotlightImpressionLogging","version":{"fr":"1.2.37","to":"1.2.50"}},
    "EnhanceLikedSongs": {"name":"enableEnhanceLikedSongs","version":{"fr":"1.1.86","to":"1.2.25"}},
    "EnhancePlaylist": {"name":"enableEnhancePlaylistProd","version":{"fr":"1.1.84","to":"1.2.25"}},
    "SurveyAds": {"name":"enableSurveyAds","version":{"fr":"1.2.43","to":"1.2.63"}},
    "EFlag": {"name":"enableEFlag","version":{"fr":"1.2.44","to":"1.2.93"}},
    "HomeImpressions": {"name":"enableHomeImpressions","version":{"fr":"1.2.44","to":"1.2.63"}},
    "SearchImpressions": {"name":"enableSearchImpressions","version":{"fr":"1.2.44","to":"1.2.63"}},
    "StageDesktopDebug": {"name":"enableTheStageDesktopDebug","version":{"fr":"1.2.51","to":""}},
    "NewAdsNpvCanvasAds": {"name":"enableNewAdsNpvCanvasAds","version":{"fr":"1.2.28","to":"1.2.51"}},
    "CanvasAds": {"name":"enableCanvasAds","version":{"fr":"1.2.52","to":"1.2.92"}},
    "ConnectedStateObserver": {"name":"enableConnectedStateObserver","version":{"fr":"1.2.53","to":""}},
    "EsperantoAdStateReportManager": {"name":"enableEsperantoAdStateReportManager","version":{"fr":"1.2.55","to":"1.2.60"}},
    "EventsInYourLibrary": {"name":"enableEventsInYourLibrary","version":{"fr":"1.2.55","to":"1.2.71"}},
    "LeavebehindsMockData": {"name":"enableLeavebehindsMockData","version":{"fr":"1.2.30","to":""}},
    "fixColorLyricsBug": {"name":"enableDynamicColors","version":{"fr":"1.2.47","to":"1.2.56"}},
    "EmbeddedNpvAds": {"name":"enableEmbeddedNpvAds","version":{"fr":"1.2.57","to":"1.2.77"}},
    "EnhancedAdsClientDeconfliction": {"name":"enableEnhancedAdsClientDeconfliction","version":{"fr":"1.2.57","to":"1.2.61"}},
    "AdCountUi": {"name":"enableAdCountUi","version":{"fr":"1.2.59","to":"1.2.82"}},
    "SaxLeaderboardAds": {"name":"enableSaxLeaderboardAds","version":{"fr":"1.2.62","to":"1.2.82"}},
    "EmbeddedAdVisibilityLogging": {"name":"enableEmbeddedAdVisibilityLogging","version":{"fr":"1.2.63","to":"1.2.77"}},
    "Hpto": {"name":"enableHpto","version":{"fr":"1.2.65","to":"1.2.94"}},
    "SponsoredPlaylistV2": {"name":"enableSponsoredPlaylistV2","version":{"fr":"1.2.66","to":"1.3.10"}},
    "SponsoredPlaylistV2ScrollCard": {"name":"enableSponsoredPlaylistV2ScrollCard","version":{"fr":"1.2.66","to":"1.3.10"}},
    "EmbeddedAdsCarousel": {"name":"enableEmbeddedAdsCarousel","version":{"fr":"1.2.73","to":""}},
    "EmbeddedAdsFetchingOverCanvas": {"name":"enableEmbeddedAdsFetchingOverCanvas","version":{"fr":"1.2.72","to":"1.2.77"}},
    "SponsoredPlaylistMockEndpoint": {"name":"enableSponsoredPlaylistMockEndpoint","version":{"fr":"1.2.74","to":""}},
    "WatchFeedPreviewReporting": {"name":"enableWatchFeedPreviewReporting","version":{"fr":"1.2.70","to":""}},
    "AgeAssuranceContent": {"name":"enableAgeAssuranceContent","version":{"fr":"1.2.77","to":""}},
    "AgeAssuranceFriendActivity": {"name":"enableAgeAssuranceFriendActivity","version":{"fr":"1.2.78","to":""}},
    "AgeAssuranceComments": {"name":"enableAgeAssuranceComments","version":{"fr":"1.2.78","to":""}},
    "AgeAssuranceProfileMenu": {"name":"enableAgeAssuranceProfileMenu","version":{"fr":"1.2.78","to":""}},
    "AgeAssuranceSettings": {"name":"enableAgeAssuranceSettings","version":{"fr":"1.2.78","to":""}},
    "UnderAgeBlockingModal": {"name":"enableUnderAgeBlockingModal","version":{"fr":"1.2.78","to":""}},
    "AdImpressionDoesNotIgnoreVisilibility": {"name":"embeddedAdImpressionDoesNotIgnoreVisilibility","version":{"fr":"1.2.78","to":"1.2.84"}},
    "MadeForYou": {"name":"enableMadeForYouEntryPoint","version":{"fr":"1.1.67","to":"1.1.95"}},
    "bypassApplyUpdateCheck": {"name":"bypassApplyUpdateCheck","version":{"fr":"1.2.84","to":"1.2.93"}},
    "ad_feedback_in_stream": {"name":"enable_ad_feedback_in_stream","version":{"fr":"1.2.88","to":""}},
    "ad_feedback_home_free": {"name":"enable_ad_feedback_home_free","version":{"fr":"1.2.93","to":""}},
    "ad_feedback_home_premium": {"name":"enable_ad_feedback_home_premium","version":{"fr":"1.2.93","to":""}},
    "ad_feedback_milestone_3": {"name":"enable_ad_feedback_milestone_3","version":{"fr":"1.2.93","to":""}},
    "HarmonyMediaPlaybackReporting": {"name":"enableHarmonyMediaPlaybackReporting","version":{"fr":"1.2.88","to":""}},
    "ad_reporting": {"name":"enable_ad_reporting","version":{"fr":"1.2.89","to":""}},
    "HptoLayoutRewrite": {"name":"enableHptoLayoutRewrite","version":{"fr":"1.2.92","to":""}},
    "EmbeddedAdHtmlDisplay": {"name":"enableEmbeddedAdHtmlDisplay","version":{"fr":"1.2.94","to":""}},
    "ImageOptimizationSentrySpanMeasurement": {"name":"enableImageOptimizationSentrySpanMeasurement","version":{"fr":"1.2.94","to":""}},
    "SentryReactRouterV6Routing": {"name":"enableSentryReactRouterV6Routing","version":{"fr":"1.2.94","to":""}},
    "SponsoredPlaylistHorizontalVideo": {"name":"enableSponsoredPlaylistHorizontalVideo","version":{"fr":"1.2.95","to":"1.3.11"}},
    "AdsSurfaceStateForAdOrchestration": {"name":"useAdsSurfaceStateForAdOrchestration","version":{"fr":"1.2.96","to":"1.3.1"}},
    "HptoHarmonyVideoPlayer": {"name":"enableHptoHarmonyVideoPlayer","version":{"fr":"1.2.96","to":""}},
    "SidekickFeedbackBanner": {"name":"enableSidekickFeedbackBanner","version":{"fr":"1.2.96","to":""}},
    "VideoAdTerminatedEvent": {"name":"enableVideoAdTerminatedEvent","version":{"fr":"1.2.98","to":"1.3.3"}},
    "SponsoredPlaylistCacheAlignedRefresh": {"name":"enableSponsoredPlaylistCacheAlignedRefresh","version":{"fr":"1.2.98","to":""}},
    "AdBreakTimeRemaining": {"name":"showAdBreakTimeRemaining","version":{"fr":"1.2.99","to":""}},
    "FocusStateAwareHptoFetch": {"name":"enableFocusStateAwareHptoFetch","version":{"fr":"1.3.3","to":""}},
    "SponsoredBy": {"name":"enableSponsoredBy","version":{"fr":"1.3.8","to":""}},
    "ClearStreamSlotOnSponsoredContextMismatch": {"name":"clearStreamSlotOnSponsoredContextMismatch","version":{"fr":"1.3.9","to":""}},
    "LeaderboardClickTracking": {"name":"enableLeaderboardClickTracking","version":{"fr":"1.3.14","to":""}}
  },
  "EnableExp": {
    "HomeViaGraphQLV2": {"name":"enableHomeViaGraphQLV2","version":{"fr":"1.1.86","to":"1.1.92"}},
    "BrowseViaPathfinder": {"name":"enableBrowseViaPathfinder","version":{"fr":"1.1.88","to":"1.2.24"}},
    "IgnoreInRecommendations": {"name":"enableIgnoreInRecommendations","version":{"fr":"1.1.87","to":"1.2.50"}},
    "Equalizer": {"name":"enableEqualizer","version":{"fr":"1.1.88","to":""}},
    "CarouselsOnHome": {"name":"enableCarouselsOnHome","version":{"fr":"1.1.93","to":"1.2.25"}},
    "AttackOnTitanEaster": {"name":"enableAttackOnTitanEasterEgg","version":{"fr":"1.2.6","to":"1.2.50"}},
    "AlbumReleaseAnniversaries": {"name":"enableAlbumReleaseAnniversaries","version":{"fr":"1.1.89","to":""}},
    "ClearAllDownloads": {"name":"enableClearAllDownloads","version":{"fr":"1.1.92","to":"1.1.98"}},
    "LeftSidebar": {"name":"enableYLXSidebar","version":{"fr":"1.2.0","to":"1.2.14"}},
    "RightSidebar": {"name":"enableRightSidebar","version":{"fr":"1.1.98","to":"1.2.23"}},
    "AddPlaylistToPlaylist": {"name":"enableAddPlaylistToPlaylist","version":{"fr":"1.1.98","to":"1.2.3"}},
    "RightSidebarLyrics": {"name":"enableRightSidebarLyrics","version":{"fr":"1.2.0","to":"1.2.61"}},
    "RightSidebarColors": {"name":"enableRightSidebarExtractedColors","version":{"fr":"1.2.1","to":"1.2.78"}},
    "SilenceTrimmer": {"name":"enableSilenceTrimmer","version":{"fr":"1.1.99","to":"1.2.93"}},
    "PlaybackSpeedIncrements": {"name":"enableSmallPlaybackSpeedIncrements","version":{"fr":"1.2.0","to":"1.2.14"}},
    "ShowFollowsSetting": {"name":"enableShowFollowsSetting","version":{"fr":"1.2.1","to":"1.2.50"}},
    "RightSidebarCredits": {"name":"enableRightSidebarCredits","version":{"fr":"1.2.7","to":"1.2.25"}},
    "WhatsNewFeed": {"name":"enableWhatsNewFeed","version":{"fr":"1.2.12","to":"1.2.16"}},
    "WhatsNewFeedMainView": {"name":"enableWhatsNewFeedMainView","version":{"fr":"1.2.17","to":"1.2.45"}},
    "RightSidebarArtistEnhanced": {"name":"enableRightSidebarArtistEnhanced","version":{"fr":"1.2.16","to":"1.2.50"}},
    "NewEntityHeaders": {"name":"enableNewEntityHeaders","version":{"fr":"1.2.15","to":"1.2.27"}},
    "ReadAlongTranscripts": {"name":"enableReadAlongTranscripts","version":{"fr":"1.2.17","to":"1.2.62"}},
    "RightSidebarTransitionAnimations": {"name":"enableRightSidebarTransitionAnimations","version":{"fr":"1.2.8","to":"1.2.33"}},
    "YLXEnhancements": {"name":"enableYLXEnhancements","version":{"fr":"1.2.18","to":"1.2.50"}},
    "SmallerLineHeight": {"name":"enableSmallerLineHeight","version":{"fr":"1.2.18","to":"1.2.23"}},
    "ConcertsInterested": {"name":"enableConcertsInterested","version":{"fr":"1.2.7","to":"1.2.62"}},
    "ConcertsForThisIsPlaylist": {"name":"enableConcertsForThisIsPlaylist","version":{"fr":"1.2.11","to":"1.2.62"}},
    "RemoteDownloads": {"name":"enableRemoteDownloads","version":{"fr":"1.2.8","to":""}},
    "AlbumCoverArtModal": {"name":"enableAlbumCoverArtModal","version":{"fr":"1.2.13","to":"1.2.50"}},
    "SmartShuffle": {"name":"enableSmartShuffle","version":{"fr":"1.2.22","to":"1.2.96"}},
    "ConcertsTicketPrice": {"name":"enableConcertsTicketPrice","version":{"fr":"1.2.15","to":"1.2.62"}},
    "DynamicNormalizer": {"name":"enableDynamicNormalizer","version":{"fr":"1.2.14","to":"1.2.60"}},
    "HeBringsNpb": {"name":"enableHeBringsNpb","version":{"fr":"1.2.14","to":"1.2.50"}},
    "AlbumPrerelease": {"name":"enableAlbumPrerelease","version":{"fr":"1.2.18","to":"1.2.50"}},
    "ButtonAlwaysVisible": {"name":"saveButtonAlwaysVisible","version":{"fr":"1.2.20","to":"1.2.27"}},
    "NpvAboutPodcast": {"name":"enableNpvAboutPodcast","version":{"fr":"1.2.20","to":"1.2.96"}},
    "QueueOnRightPanel": {"name":"enableQueueOnRightPanel","version":{"fr":"1.2.26","to":"1.2.61"}},
    "RecentlyPlayedShortcut": {"name":"enableRecentlyPlayedShortcut","version":{"fr":"1.2.21","to":"1.2.25"}},
    "EncoreCards": {"name":"enableEncoreCards","version":{"fr":"1.2.26","to":"1.2.33"}},
    "Plus": {"name":"enableAlignedCuration","version":{"fr":"1.2.21","to":"1.2.50"}},
    "AlignedCurationSavedIn": {"name":"enableAlignedCurationSavedIn","version":{"fr":"1.2.40","to":"1.2.47"}},
    "ViewMode": {"name":"enableViewMode","version":{"fr":"1.2.24","to":"1.2.99"}},
    "UserTopContent": {"name":"showUserTopContent","version":{"fr":"1.2.22","to":"1.2.89"}},
    "EightShortcuts": {"name":"enableEightShortcuts","version":{"fr":"1.2.26","to":"1.2.45"}},
    "NPVCredits": {"name":"enableNPVCredits","version":{"fr":"1.2.26","to":"1.2.26"}},
    "NPVCredits2": {"name":"enableNPVCreditsWithLinkability","version":{"fr":"1.2.27","to":"1.2.50"}},
    "BanArtistAction": {"name":"enableBanArtistAction","version":{"fr":"1.2.27","to":"1.2.42"}},
    "ArtistBans": {"name":"enableArtistBans","version":{"fr":"1.2.43","to":"1.2.50"}},
    "LyricsFullAvailabilityCheck": {"name":"enableLyricsFullAvailabilityCheck","version":{"fr":"1.2.43","to":""}},
    "GlobalNavBar": {"name":"enableGlobalNavBar","version":{"fr":"1.2.27","to":"1.2.29"}},
    "NotificationCenter": {"name":"enableNotificationCenter","version":{"fr":"1.2.75","to":""}},
    "DevicePickerSidePanel": {"name":"enableDevicePickerSidePanel","version":{"fr":"1.2.30","to":"1.2.45"}},
    "Otfn": {"name":"enableOtfn","version":{"fr":"1.2.31","to":""}},
    "FullscreenMode": {"name":"enableFullscreenMode","version":{"fr":"1.2.31","to":""}},
    "NewConnectBar": {"name":"enableNewConnectBar","version":{"fr":"1.2.14","to":"1.2.35"}},
    "ResizableTracklistColumns": {"name":"enableResizableTracklistColumns","version":{"fr":"1.2.28","to":"1.2.66"}},
    "QueueOnRightPanelAnimations": {"name":"enableQueueOnRightPanelAnimations","version":{"fr":"1.2.32","to":"1.2.50"}},
    "LikedSongsFilterTags": {"name":"enableLikedSongsFilterTags","version":{"fr":"1.2.29","to":""}},
    "MiniPlayer": {"name":"enablePiPMiniPlayer","version":{"fr":"1.2.32","to":""}},
    "MiniPlayerVideo": {"name":"enablePiPMiniPlayerVideo","version":{"fr":"1.2.32","to":""}},
    "PremiumUserForMiniPlayer": {"name":"enablePremiumUserForMiniPlayer","version":{"fr":"1.2.32","to":""}},
    "HomeSubfeeds": {"name":"enableHomeSubfeeds","version":{"fr":"1.2.23","to":"1.2.44"}},
    "SidebarAnimations": {"name":"enableSidebarAnimations","version":{"fr":"1.2.34","to":"1.2.37"}},
    "RightSidebarCollapsible": {"name":"enableRightSidebarCollapsible","version":{"fr":"1.2.34","to":"1.2.37"}},
    "Spotlight": {"name":"enableSpotlight","version":{"fr":"1.2.37","to":"1.2.62"}},
    "SharingButtonOnMiniPlayer": {"name":"enableSharingButtonOnMiniPlayer","version":{"fr":"1.2.39","to":"1.2.43"}},
    "PrereleaseRadar": {"name":"enablePrereleaseRadar","version":{"fr":"1.2.39","to":"1.2.45"}},
    "PremiumOnlyModal": {"name":"disablePremiumOnlyModal","version":{"fr":"1.2.39","to":"1.2.95"}},
    "CenteredLayout": {"name":"enableCenteredLayout","version":{"fr":"1.2.39","to":"1.2.50"}},
    "Lyrics": {"name":"enableLyrics","version":{"fr":"1.2.41","to":""}},
    "SeekWithArrowKeys": {"name":"enableSeekWithArrowKeys","version":{"fr":"1.2.44","to":"1.2.44"}},
    "HomeCarousels": {"name":"enableHomeCarousels","version":{"fr":"1.2.44","to":"1.2.62"}},
    "canvasHome": {"name":"enableHybridHomeFeedBaseline","version":{"fr":"1.2.42","to":"1.2.62"}},
    "canvasHomeAudioPreviews": {"name":"enableFeedBaselineAudioPreviews","version":{"fr":"1.2.45","to":""}},
    "HomePin": {"name":"enableHomePin","version":{"fr":"1.2.45","to":""}},
    "RecentSearchesDropdown": {"name":"enableRecentSearchesDropdown","version":{"fr":"1.2.45","to":"1.2.52"}},
    "NearbyJams": {"name":"enableNearbyJams","version":{"fr":"1.2.52","to":"1.2.97"}},
    "TrackBans": {"name":"enableContextualTrackBans","version":{"fr":"1.2.52","to":"1.2.83"}},
    "ArtistLikedSongs": {"name":"enableArtistLikedSongs","version":{"fr":"1.1.67","to":"1.2.17"}},
    "ConcertsNotInterested": {"name":"enableConcertsNotInterested","version":{"fr":"1.2.53","to":""}},
    "GlobalCreateButton": {"name":"enableGlobalCreateButton","version":{"fr":"1.2.53","to":"1.2.56"}},
    "ZoomSettingsUIDesktop": {"name":"enableZoomSettingsUIDesktop","version":{"fr":"1.2.53","to":"1.2.57"}},
    "AmbientModeForMiniplayer": {"name":"enableAmbientModeForMiniplayer","version":{"fr":"1.2.55","to":"1.2.61"}},
    "PeekNpv": {"name":"enablePeekNpv","version":{"fr":"1.2.53","to":"1.2.96"}},
    "AlignedPanelHeaders": {"name":"enableAlignedPanelHeaders","version":{"fr":"1.2.57","to":"1.2.62"}},
    "UserCommentsForEpisodes": {"name":"enableUserCommentsForEpisodes","version":{"fr":"1.2.56","to":""}},
    "AdsPrioritizeCanvas": {"name":"embeddedAdsPrioritizeCanvas","version":{"fr":"1.2.58","to":""}},
    "NewOverlayScrollbars": {"name":"enableNewOverlayScrollbars","version":{"fr":"1.2.58","to":"1.2.81"}},
    "FullscreenLibrary": {"name":"enableFullscreenLibrary","version":{"fr":"1.2.58","to":""}},
    "ImprovedCinemaMode": {"name":"enableImprovedCinemaMode","version":{"fr":"1.2.50","to":"1.2.62"}},
    "ImprovedCinemaModeCanvas": {"name":"enableImprovedCinemaModeCanvas","version":{"fr":"1.2.56","to":"1.2.96"}},
    "YlxReverseSorting": {"name":"enableYlxReverseSorting","version":{"fr":"1.2.60","to":"1.2.94"}},
    "BackendSearchHistory": {"name":"enableBackendSearchHistory","version":{"fr":"1.2.60","to":"1.2.85"}},
    "SyncingSearchHistoryToBackend": {"name":"enableSyncingSearchHistoryToBackend","version":{"fr":"1.2.75","to":"1.2.85"}},
    "WatchFeedEntityPages": {"name":"enableWatchFeedEntityPages","version":{"fr":"1.2.56","to":""}},
    "WatchFeed": {"name":"enableWatchFeed","version":{"fr":"1.2.56","to":""}},
    "LyricsScrollToCurrentLineButton": {"name":"enableLyricsScrollToCurrentLineButton","version":{"fr":"1.2.65","to":"1.2.76"}},
    "PiPMiniPlayerSettings": {"name":"enablePiPMiniPlayerSettings","version":{"fr":"1.2.65","to":""}},
    "SearchSuggestions": {"name":"enableSearchSuggestions","version":{"fr":"1.2.66","to":""}},
    "PiPMiniPlayerQueue": {"name":"enablePiPMiniPlayerQueue","version":{"fr":"1.2.67","to":""}},
    "SleepTimer": {"name":"enableSleepTimer","version":{"fr":"1.2.69","to":""}},
    "TracklistColumnsSorting": {"name":"enableTracklistColumnsSorting","version":{"fr":"1.2.69","to":"1.2.96"}},
    "ContextMenuShortcuts": {"name":"enableContextMenuShortcuts","version":{"fr":"1.2.69","to":""}},
    "CommentThreadsReactionsForEpisodes": {"name":"enableCommentThreadsReactionsForEpisodes","version":{"fr":"1.2.74","to":"1.2.81"}},
    "ExcludeTrackFromTasteProfile": {"name":"enableExcludeTrackFromTasteProfile","version":{"fr":"1.2.73","to":""}},
    "LauncherAutoStartToggle": {"name":"enableLauncherAutoStartToggle","version":{"fr":"1.2.71","to":""}},
    "ProfileVisibilityControls": {"name":"enableProfileVisibilityControls","version":{"fr":"1.2.74","to":"1.2.85"}},
    "ShuffleSettings": {"name":"enableShuffleSettings","version":{"fr":"1.2.74","to":""}},
    "YlxMultiSelect": {"name":"enableYlxMultiSelect","version":{"fr":"1.2.72","to":""}},
    "MoreLikeThisPlaylist": {"name":"enableMoreLikeThisPlaylist","version":{"fr":"1.2.32","to":""}},
    "Tiltable3DArtwork": {"name":"enableTiltable3DArtwork","version":{"fr":"1.2.76","to":"1.3.10"}},
    "ExclusiveModeSetting": {"name":"enableExclusiveModeSetting","version":{"fr":"1.2.78","to":""}},
    "ForceVolumeInExclusiveMode": {"name":"enableForceVolumeInExclusiveMode","version":{"fr":"1.2.82","to":""}},
    "ListPrivateByDefaultSetting": {"name":"enableListPrivateByDefaultSetting","version":{"fr":"1.2.78","to":""}},
    "Wrapped2025ListenCount": {"name":"enableWrapped2025ListenCount","version":{"fr":"1.2.80","to":""}},
    "MagpiePrompting": {"name":"enableMagpiePrompting","version":{"fr":"1.2.77","to":""}},
    "MagpieScheduling": {"name":"enableMagpieScheduling","version":{"fr":"1.2.77","to":""}},
    "MagpieCuration": {"name":"enableMagpieCuration","version":{"fr":"1.2.81","to":""}},
    "Magpie": {"name":"enableMagpie","version":{"fr":"1.2.77","to":""}},
    "MagpieAudiobookRows": {"name":"enableMagpieAudiobookRows","version":{"fr":"1.2.92","to":""}},
    "PlaylistExtenderBpmKey": {"name":"enablePlaylistExtenderBpmKey","version":{"fr":"1.2.82","to":"1.2.94"}},
    "ShareActionBarButton": {"name":"enableShareActionBarButton","version":{"fr":"1.2.86","to":""}},
    "ShareDialog": {"name":"enableShareDialog","version":{"fr":"1.2.86","to":""}},
    "UserVideoSettings": {"name":"enableUserVideoSettings","version":{"fr":"1.2.86","to":"1.2.95"}},
    "VideoQualityEnabled": {"name":"isVideoQualityEnabled","version":{"fr":"1.2.84","to":""}},
    "AdFeedbackEmbeddedNpvCarouselKillSwitch": {"name":"enable_ad_feedback_embedded_npv_carousel","version":{"fr":"1.2.86","to":""}},
    "AdFeedbackEmbeddedNpvDisplayKillSwitch": {"name":"enable_ad_feedback_embedded_npv_display","version":{"fr":"1.2.86","to":""}},
    "LikedSongsMakePlaylist": {"name":"enableLikedSongsMakePlaylist","version":{"fr":"1.2.89","to":""}},
    "UserTopTracks": {"name":"enableUserTopTracks","version":{"fr":"1.2.90","to":""}},
    "crossfade_enabled": {"name":"crossfade_enabled","version":{"fr":"1.2.89","to":""}},
    "LeaderboardEmptySlotHandling": {"name":"enableLeaderboardEmptySlotHandling","version":{"fr":"1.2.94","to":"1.2.97"}},
    "EntityHeaderNew": {"name":"enableEntityHeaderNew","version":{"fr":"1.2.95","to":""}},
    "ContextMenuLayoutV2": {"name":"enableContextMenuLayoutV2","version":{"fr":"1.2.96","to":""}},
    "CanvasContextMenuToggle": {"name":"enableCanvasContextMenuToggle","version":{"fr":"1.2.96","to":"1.3.1"}},
    "MusicVideos": {"name":"enableMusicVideos","version":{"fr":"1.2.96","to":""}},
    "VideoShelfPreviews": {"name":"enableVideoShelfPreviews","version":{"fr":"1.2.96","to":""}},
    "PiPMiniPlayerPositionRestore": {"name":"enablePiPMiniPlayerPositionRestore","version":{"fr":"1.3.2","to":""}},
    "AiPersonaBadge": {"name":"enableAiPersonaBadge","version":{"fr":"1.3.5","to":""}},
    "AiPersonaBadgeInTrackRows": {"name":"enableAiPersonaBadgeInTrackRows","version":{"fr":"1.3.5","to":""}},
    "PlaylistToolbarOnUserPlaylists": {"name":"enablePlaylistToolbarOnUserPlaylists","version":{"fr":"1.3.4","to":""}},
    "PlaylistToolbarEverywhere": {"name":"enablePlaylistToolbarEverywhere","version":{"fr":"1.3.9","to":"1.3.9"}},
    "PlaylistToolbarOnSpotifySets": {"name":"enablePlaylistToolbarOnSpotifySets","version":{"fr":"1.3.10","to":""}},
    "VideoSearch": {"name":"enableVideoSearch","version":{"fr":"1.3.12","to":""}}
  },
  "CustomExp": {
    "SocialConnectOnDesktop": {"name":"enableSocialConnectOnDesktop","value":"ENABLED","version":{"fr":"1.2.21","to":"1.2.50"}},
    "SocialConnectOnDesktopWebPlayer": {"name":"enableSocialConnectOnDesktopWebPlayer","value":"ENABLED","version":{"fr":"1.2.21","to":"1.2.50"}},
    "MandalorianEaster": {"name":"enableMandalorianEasterEgg","value":"HELMET_AND_SOUND","version":{"fr":"1.2.10","to":""}},
    "NavAlt": {"name":"enableNavAltExperiment","value":"ENABLED_CENTER","version":{"fr":"1.1.94","to":"1.1.96"}},
    "NavAlt2": {"name":"enableNavAltExperiment2","value":"ENABLED_CENTER","version":{"fr":"1.1.97","to":"1.2.2"}},
    "LyricsUpsell": {"name":"forceLyricsUpsell","value":"CONTROL","version":{"fr":"1.2.19","to":""}},
    "InternalTrackSearch": {"name":"enableInternalTrackSearch","value":"VARIANT","version":{"fr":"1.2.19","to":"1.2.47"}},
    "TrackRecommender": {"name":"enableTrackInternalLinkRecommender","value":"canonical-top-position","version":{"fr":"1.2.19","to":"1.2.33"}},
    "GlobalNavBar": {"name":"enableGlobalNavBar","value":"home-next-to-search","version":{"fr":"1.2.30","to":"1.2.45"}},
    "VideosPremiumUpsell": {"name":"musicVideosPremiumUpsell","value":"CONTROL","version":{"fr":"1.2.31","to":"1.2.93"}},
    "CanvasNpv": {"name":"enableCanvasNpv","value":"canvas-play-loop","version":{"fr":"1.2.33","to":"1.2.62"}},
    "shareButtonPositioning": {"name":"shareButtonPositioning","value":"NPV_ALWAYS_VISIBLE","version":{"fr":"1.2.39","to":"1.2.50"}},
    "CreateButton": {"name":"enableCreateButton","value":"your_library","version":{"fr":"1.2.57","to":"1.2.81"}},
    "AdsDismissTimeInterval": {"name":"embeddedAdsDismissTimeInterval","value":"0","version":{"fr":"1.2.59","to":"1.2.84"}},
    "AdsRefreshTimeInterval": {"name":"embeddedAdsRefreshTimeInterval","value":"99999","version":{"fr":"1.2.59","to":""}},
    "SpotifyOnboardingChecklist": {"name":"enableSpotifyOnboardingChecklist","value":"control","version":{"fr":"1.2.60","to":""}},
    "LyricsVariationsInNPV": {"name":"enableLyricsVariationsInNPV","value":"REDUCED_VISIBILITY","version":{"fr":"1.2.66","to":"1.3.10"}},
    "SkipNextTooltip": {"name":"enableSkipNextTooltip","value":"expanded","version":{"fr":"1.2.65","to":""}},
    "OutroPreviewReporting": {"name":"enableOutroPreviewReporting","value":"DISABLED","version":{"fr":"1.2.70","to":""}},
    "LibraryImportSettings": {"name":"enableLibraryImportSettings","value":"enabled","version":{"fr":"1.2.73","to":"1.2.85"}},
    "SearchResultsAsList": {"name":"enableSearchResultsAsList","value":"LIST_WITH_TOP_RESULT","version":{"fr":"1.2.73","to":""}}
  }
} };
  const DEFAULTS = { enabled: true, hideUpsell: true, followSpotx: true };
  const PRODUCT_PAIRS = { ads: "0", catalogue: "premium", product: "premium", type: "premium" };
  const HIDE_CSS = [
    ".main-leaderboardComponent-container",
    ".sponsor-container",
    ".main-topBar-UpgradeButton",
    ".main-contextMenu-menuItem a[href^=\"https://www.spotify.com/premium/\"]",
    "#leaderboard-ad-element",
    "#view-billboard-ad",
    "div[data-testid*=\"hpto\"]",
    "[data-testid=\"billboard-minimized\"]",
    "[data-testid=\"billboard-image-link\"]",
    "[data-testid=\"home-ad-card\"]",
    "[data-testid=\"home-ads-container\"]",
    "[data-testid*=\"home-ad-\"]",
    "[data-testid=\"signup-bar\"]",
    "[data-testid=\"upgrade-button\"]",
    "[data-testid=\"sponsored-playlist\"]",
    "div:has(> .main-leaderboardComponent-container)",
  ];

  const state = { version: VERSION, steps: {}, errors: [], experiments: { source: "none", applied: [] } };
  window.Adfree = {
    status: () => JSON.parse(JSON.stringify(state)),
    settings: () => readSettings(),
    refresh: () => applyExperiments(true),
  };

  const sleep = (ms) => new Promise((r) => setTimeout(r, ms));
  const note = (step, ok, detail) => {
    state.steps[step] = ok ? "ok" : "failed";
    if (!ok && detail) state.errors.push(`${step}: ${detail?.message ?? detail}`);
  };
  const waitFor = async (get, tries = 200, ms = 100) => {
    for (let i = 0; i < tries; i++) {
      try {
        const v = get();
        if (v) return v;
      } catch {}
      await sleep(ms);
    }
    return undefined;
  };

  function readSettings() {
    try {
      return { ...DEFAULTS, ...JSON.parse(localStorage.getItem(SETTINGS_KEY) || "{}") };
    } catch {
      return { ...DEFAULTS };
    }
  }
  function writeSettings(s) {
    localStorage.setItem(SETTINGS_KEY, JSON.stringify(s));
  }

  function parseVersion(v) {
    return String(v || "")
      .split(".")
      .slice(0, 3)
      .map((n) => Number.parseInt(n, 10) || 0);
  }
  function cmp(a, b) {
    for (let i = 0; i < 3; i++) {
      const d = (a[i] || 0) - (b[i] || 0);
      if (d) return d;
    }
    return 0;
  }
  function inRange(ver, fr, to) {
    if (!fr) return false;
    if (cmp(parseVersion(fr), ver) > 0) return false;
    if (to && cmp(parseVersion(to), ver) < 0) return false;
    return true;
  }

  function selectExperiments(patches, ver) {
    const o = patches?.others || {};
    const out = [];
    const pick = (group, kind) => {
      for (const [key, e] of Object.entries(o[group] || {})) {
        if (!e?.name || e.disable === true) continue;
        if (!AD_EXP.test(key) && !AD_EXP.test(e.name)) continue;
        if (!inRange(ver, e.version?.fr, e.version?.to)) continue;
        if (kind === "custom") out.push({ name: e.name, value: String(e.value ?? "") });
        else out.push({ name: e.name, value: kind === "enable" });
      }
    };
    pick("DisableExp", "disable");
    pick("EnableExp", "enable");
    pick("CustomExp", "custom");
    return out;
  }

  async function fetchPatches() {
    for (const url of SOURCES) {
      const ctl = new AbortController();
      const timer = setTimeout(() => ctl.abort(), 8000);
      try {
        const res = await fetch(url, { signal: ctl.signal, cache: "no-store" });
        if (!res.ok) continue;
        const json = await res.json();
        if (json?.others?.DisableExp) return json;
      } catch {
      } finally {
        clearTimeout(timer);
      }
    }
    return null;
  }

  function compact(patches) {
    const o = patches.others;
    const strip = (g) =>
      Object.fromEntries(
        Object.entries(o[g] || {}).map(([k, e]) => [k, { name: e.name, value: e.value, version: e.version, disable: e.disable }]),
      );
    return { others: { DisableExp: strip("DisableExp"), EnableExp: strip("EnableExp"), CustomExp: strip("CustomExp") } };
  }

  let latest = null;

  async function loadPatches(force) {
    let cached = latest;
    try {
      cached = cached || JSON.parse(localStorage.getItem(CACHE_KEY) || "null");
    } catch {}
    if (!force && cached?.data && cached.at && Date.now() - cached.at < CACHE_TTL) return { data: cached.data, source: "cache" };
    const fresh = await fetchPatches();
    if (fresh) {
      const data = compact(fresh);
      latest = { at: Date.now(), data };
      try {
        localStorage.setItem(CACHE_KEY, JSON.stringify(latest));
      } catch {}
      return { data, source: "spotx" };
    }
    if (cached?.data) return { data: cached.data, source: "stale-cache" };
    return { data: FALLBACK, source: "bundled" };
  }

  async function setRemoteConfig(list) {
    const api = Spicetify.Platform?.RemoteConfigDebugAPI;
    const applied = [];
    const failed = [];
    if (api?.getProperties && api?.setOverride) {
      const props = await api.getProperties();
      for (const exp of list) {
        const ref = props.find((p) => p?.name === exp.name && (p?.source === "web" || !p?.source));
        if (!ref) continue;
        let value = exp.value;
        if (ref.type === "number") value = Number(value);
        else if (ref.type === "boolean") value = value === true || value === "true";
        if (ref.localValue === value) continue;
        try {
          await api.setOverride({ ref, value }, { autoRunOverrideEffects: true });
          applied.push(exp.name);
        } catch {
          failed.push(exp.name);
        }
      }
      return { applied, failed };
    }
    if (api?.setOverride) {
      for (const exp of list) {
        const type = typeof exp.value === "boolean" ? "boolean" : /^\d+$/.test(exp.value) ? "number" : "enum";
        const value = type === "number" ? Number(exp.value) : exp.value;
        try {
          await api.setOverride({ source: "web", type, name: exp.name }, value);
          applied.push(exp.name);
        } catch {
          failed.push(exp.name);
        }
      }
      return { applied, failed };
    }
    if (Spicetify.RemoteConfigResolver?.value?.setOverrides && typeof Spicetify.createInternalMap === "function") {
      const map = Object.fromEntries(list.map((e) => [e.name, e.value]));
      Spicetify.RemoteConfigResolver.value.setOverrides(Spicetify.createInternalMap(map));
      return { applied: list.map((e) => e.name), failed };
    }
    throw new Error("no remote config API");
  }

  let queue = Promise.resolve();

  function applyExperiments(force = false) {
    queue = queue.then(() => applyNow(force));
    return queue;
  }

  async function applyNow(force) {
    try {
      const ver = parseVersion(Spicetify.Platform?.version);
      const { data, source } = await loadPatches(force);
      const list = selectExperiments(data, ver);
      const { applied, failed } = await setRemoteConfig(list);
      state.experiments = { source, wanted: list.length, applied, failed };
      note("experiments", !failed.length, failed.length ? new Error(`Spotify refused ${failed.length} of ${list.length}`) : undefined);
      return state.experiments;
    } catch (e) {
      note("experiments", false, e);
      return null;
    }
  }

  function injectCss() {
    if (document.getElementById("adfree-css")) return;
    const style = document.createElement("style");
    style.id = "adfree-css";
    const upgrade = Spicetify.Locale?.get?.("upgrade.tooltip.title");
    const extra = upgrade && typeof upgrade === "string" ? [`button[title="${CSS.escape(upgrade)}"]`, `button[aria-label="${CSS.escape(upgrade)}"]`] : [];
    style.textContent = `${[...HIDE_CSS, ...extra].join(",")}{display:none !important}`;
    document.head.appendChild(style);
  }

  async function loadModules() {
    const queue = await waitFor(() => window.rspackChunk || window.webpackChunkclient_web || window.rspackChunkclient_web, 100, 50);
    if (!queue) return { cache: [], fns: [] };
    const req = queue.push([[Symbol(NAME)], {}, (r) => r]);
    const factories = new Set(Object.values(req.m));
    const cache = [];
    for (const id of Object.keys(req.m)) {
      try {
        cache.push(req(id));
      } catch {}
    }
    const fns = [];
    for (const mod of cache) {
      if (!mod || typeof mod !== "object") continue;
      let values;
      try {
        values = Object.values(mod);
      } catch {
        continue;
      }
      for (const v of values) {
        if (typeof v === "function" && !factories.has(v)) fns.push(v);
        else if (v && typeof v === "object") {
          try {
            for (const w of Object.values(v)) if (typeof w === "function" && !factories.has(w)) fns.push(w);
          } catch {}
        }
      }
    }
    return { cache, fns };
  }

  function makeClient(fns, ids, transport) {
    const C = fns.find((f) => ids.includes(f?.SERVICE_ID));
    return C ? new C(transport) : null;
  }

  async function runSteps(steps) {
    let failed = null;
    for (const step of steps) {
      try {
        await step();
      } catch (e) {
        failed = failed || e || new Error("unknown error");
      }
    }
    return failed;
  }

  async function startCore() {
    const { Platform } = Spicetify;
    const managers = await waitFor(() => (Platform?.AdManagers?.audio ? Platform.AdManagers : undefined));
    if (!managers) throw new Error("AdManagers not found");
    const user = Platform.UserAPI;
    const productState = user?._product_state || user?._product_state_service || Platform.ProductStateAPI?.productStateApi;
    if (!productState?.putOverridesValues) throw new Error("ProductState API not found");
    const ver = parseVersion(Platform.version);
    const bigint = cmp(ver, [1, 2, 82]) >= 0;
    const { cache, fns } = await loadModules();
    const transport = productState.transport;
    const slotsClient = makeClient(fns, ["spotify.ads.esperanto.slots.proto.Slots", "spotify.ads.esperanto.proto.Slots"], transport);
    const testingClient = makeClient(fns, ["spotify.ads.esperanto.testing.proto.Testing", "spotify.ads.esperanto.proto.Testing"], transport);
    const settingsClient =
      cache.find((m) => m?.settingsClient)?.settingsClient ||
      makeClient(fns, ["spotify.ads.esperanto.settings.proto.Settings", "spotify.ads.esperanto.proto.Settings"], transport);

    const forcePremium = async () => {
      try {
        await productState.putOverridesValues({ pairs: PRODUCT_PAIRS });
        note("productState", true);
      } catch (e) {
        note("productState", false, e);
      }
    };

    const disableManagers = async () => {
      const m = Platform.AdManagers;
      const off = async (x) => {
        if (typeof x?.disable === "function") await x.disable();
      };
      try {
        if (testingClient?.addPlaytime) await testingClient.addPlaytime({ seconds: -100000000000 });
        else await Spicetify.CosmosAsync?.post("sp://ads/v1/testing/playtime", { value: -100000000000 });
      } catch {}
      const failed = await runSteps([
        () => off(m.audio),
        () => {
          if (m.audio) m.audio.isNewAdsNpvEnabled = false;
        },
        () => off(m.billboard),
        () => m.leaderboard?.disableLeaderboard?.(),
        () => off(m.sponsoredPlaylist),
        () => off(m.inStreamApi),
        () => off(m.vto?.manager),
        () => {
          if (m.vto) m.vto.isNewAdsNpvEnabled = false;
        },
        () => off(m.embeddedAd?.embeddedAdManager),
      ]);
      note("adManagers", !failed, failed);
    };

    const muteSlot = async (slotId) => {
      if (!slotId) return;
      const zero = bigint ? 0n : "0";
      const steps = [
        () => managers.audio?.inStreamApi?.adsCoreConnector?.clearSlot?.(slotId),
        () => slotsClient?.clearAllAds?.({ slotId }),
        () => settingsClient?.updateAdServerEndpoint?.({ slotIds: [slotId], url: "http://localhost/no/thanks" }),
        () => settingsClient?.updateStreamTimeInterval?.({ slotId, timeInterval: zero }),
        () => settingsClient?.updateSlotEnabled?.({ slotId, enabled: false }),
        () => settingsClient?.updateDisplayTimeInterval?.({ slotId, timeInterval: zero }),
      ];
      const failed = await runSteps(steps);
      note(`slot:${slotId}`, !failed, failed);
    };

    let slots = [];
    try {
      if (slotsClient?.getSlots) slots = (await slotsClient.getSlots()).adSlots || [];
      else slots = (await Spicetify.CosmosAsync.get("sp://ads/v1/slots")) || [];
      note("slots", true);
    } catch (e) {
      note("slots", false, e);
    }
    const ids = [...new Set(slots.map((s) => s.slotId || s.slot_id).filter(Boolean))];
    state.slots = ids;

    const onSlot = (data) => {
      muteSlot(data?.adSlotEvent?.slotId);
      disableManagers();
    };
    for (const id of ids) {
      try {
        managers.audio.inStreamApi.adsCoreConnector.subscribeToSlot(id, onSlot);
      } catch {}
      muteSlot(id);
    }

    await forcePremium();
    await disableManagers();
    try {
      productState.subValues({ keys: Object.keys(PRODUCT_PAIRS) }, () => {
        forcePremium();
        disableManagers();
      });
    } catch {}
    setTimeout(() => ids.forEach(muteSlot), 5000);
  }

  function buildMenu(settings) {
    const { Menu } = Spicetify;
    if (!Menu?.SubMenu || !Menu?.Item) return;
    const toggles = [
      ["enabled", "Block ads"],
      ["hideUpsell", "Hide upgrade buttons and banners"],
      ["followSpotx", "Follow SpotX ad experiment list"],
    ];
    const items = toggles.map(
      ([key, label]) =>
        new Menu.Item(label, settings[key], (self) => {
          const s = readSettings();
          s[key] = !s[key];
          writeSettings(s);
          self.setState(s[key]);
          Spicetify.showNotification?.("Adfree: restart Spotify to apply this change");
        }),
    );
    items.push(
      new Menu.Item("Update SpotX list now", false, async () => {
        const done = await applyExperiments(true);
        let text = "could not reach SpotX, so the saved list stays in use";
        if (!done) text = "the SpotX list could not be applied";
        else if (done.failed.length) text = `Spotify refused ${done.failed.length} of the ${done.wanted} settings in the SpotX list`;
        else if (done.source === "spotx") text = `SpotX list is up to date (${done.applied.length} changed)`;
        Spicetify.showNotification?.(`Adfree: ${text}`, !done || done.failed.length > 0);
      }),
    );
    new Menu.SubMenu("Adfree", items).register();
  }

  await waitFor(() => Spicetify?.Platform && Spicetify?.Menu && Spicetify?.CosmosAsync);
  const settings = readSettings();
  buildMenu(settings);
  if (!settings.enabled) return;
  if (settings.hideUpsell) injectCss();
  try {
    await startCore();
    note("core", true);
  } catch (e) {
    note("core", false, e);
  }
  if (settings.followSpotx) {
    await applyExperiments(false);
    setTimeout(() => applyExperiments(false), 3000);
  }
})();
#END

#FILE:adfree-patch.ini
@_find_901 = (?i)(this\.(?:productStateApi|_product_state)(?:_service)?=([\w$]+))(\}|,this\.cache=[\w$]+,this\.productStateApi|,this\.productStateApi|,this\._events)
@_repl_all_901 = ${1},${2}?.putOverridesValues?.({pairs:{ads:'0',catalogue:'premium',product:'premium',type:'premium',name:'Spotify','unrestricted':'1'}})${3}
@_find_902 = (?i)\b(adsEnabled[:=])!0
@_repl_all_902 = ${1}!1
@_find_903 = (?i)((?:ADS_PREMIUM,isPremium:|\.isPremium=))[\w$]+(?:\.payload)?(.{20,300}?isHptoHidden[:=])[\w$]+(?:\.payload)?
@_repl_all_903 = ${1}true${2}true
@_find_904 = (?i)/(?:leavebehinds/mock|leavebehinds|mock|sponsoredplaylist)/
@_repl_all_904 = /localhost/
@_find_905 = (?i)(\x22)\(min-width: 1024px\)\x22
@_repl_all_905 = ${1}(min-width: 9999990px)${1}
@_find_906 = (?i)=>\{([^{\x22\n]*\x22loggedin_upgrade_menu)
@_repl_all_906 = =>{ return null; ${1}
#END

#FILE:credits.txt
CREDITS AND LICENCES

Made by Pops
  https://github.com/LostMorality/SpicyEasy
  MIT License
  Copyright (c) 2026 Pops

This installer is free. It is not made or approved by Spotify, Spicetify,
SpotX or anyone else named here. Spotify is a trademark of Spotify AB.


PARTS THAT ARE INSIDE THIS INSTALLER

adblockify, by rxri
  https://github.com/rxri/spicetify-extensions
  Adfree's way of blocking ads while Spotify runs is based on it.
  MIT License, full text below.
  Copyright (c) 2021-2023 CharlieS1103
  Copyright (c) 2024 ririxi

SpotX, by amd64fox and contributors
  https://github.com/SpotX-Official/SpotX
  Adfree's list of ad switches and its ad text patches come from it.
  MIT License, full text below.
  Copyright (c) 2021-2026 amd64fox


PARTS THAT ARE DOWNLOADED FROM THEIR OWN MAKERS

These are not inside this installer. It gets them from their official pages.

Spicetify, by the Spicetify team
  https://github.com/spicetify/cli
  GNU Lesser General Public License 2.1

Spicetify Marketplace, by the Spicetify team
  https://github.com/spicetify/marketplace
  MIT License

SpotX (Max ad blocking only)
  https://github.com/SpotX-Official/SpotX
  MIT License

Spotify, by Spotify AB
  https://www.spotify.com
  Spotify's own terms


THE MIT LICENSE
This is the licence of this installer and of the adblockify and SpotX parts,
with the copyright lines shown above.

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.
#END

#FILE:update-key.xml
<RSAKeyValue><Modulus>r+vtQkEEDPvSejFoXmcK+HJqcdaGANrrRj9UjZd7QHEsPMAAHq8eQSFHj2IfiyMzlW0C12Pb19JiZ0afLp+1AKLCBQXz0S/pNn6+JvxVSqPgRGmsUrZwc8zo//0chvEqMDHhi26mNZe/3E3Iw71B7GTQb7OSymI13KT8GbGGtw7M0Lzm1Jxr0KqLI81rUrY/jfF0NoETBYZmXQlwl4HjgxpLYniK1dgV2Oom08nTpfZWsrXgyOcWXdKCMFySziBGse5SjkMtM36eup3AZhRmUtlimEdkP5M80GA7p9DLFavhJtueRvc8EypNubAAqDgRcK5zQ1gSsg+rmFfJF7haXBqtbdm14zG2CxSCr1r0XY8yCh1LT65jks/kR7tDYdniftDAxDeQE3+c77Z2O8dFE/j42zt+0nvPVCVM8Qmprvy9zwkJ1SfQUO6Zmy/NZRDmHL0ra+ayBGJ1BkOnJNUpi6qXATZfa+c7PXglbU98fT/ZmfA4pcggJYkyylUcb7z9</Modulus><Exponent>AQAB</Exponent></RSAKeyValue>
#END
