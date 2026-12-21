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
set "SPX_UPDATE_URL="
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
