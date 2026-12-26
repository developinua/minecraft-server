@echo off
setlocal
rem Connects this computer to Nazar's Minecraft server through Cloudflare.
title Minecraft connection
set "HOST=play.nndance.space"
set "PORT=25565"
set "DIR=%LOCALAPPDATA%\MinecraftJoin"
set "CF=%DIR%\cloudflared.exe"
set "SIGNIN=%DIR%\signin.log"
set "NEWICON="

cls
echo NAZAR'S MINECRAFT SERVER
echo.
if not exist "%DIR%" mkdir "%DIR%"

rem The first run puts a Nazar's Minecraft Server shortcut with the rabbit icon on the desktop.
if not exist "%~dp0rabbit.ico" goto shortcutdone
if /i "%~dp0"=="%DIR%\" goto shortcutdone
type "%~f0" > "%DIR%\join-windows.bat"
if exist "%DIR%\rabbit.ico" goto shortcutdone
powershell.exe -NoProfile -Command "$ErrorActionPreference='Stop'; $d=$env:DIR; $s=(New-Object -ComObject WScript.Shell).CreateShortcut([Environment]::GetFolderPath('Desktop')+'\Nazar''s Minecraft Server.lnk'); $s.TargetPath=$d+'\join-windows.bat'; $s.WorkingDirectory=$d; $s.IconLocation=$d+'\rabbit.ico'; $s.Save()" >nul 2>nul
if errorlevel 1 goto shortcutdone
copy /y "%~dp0rabbit.ico" "%DIR%\rabbit.ico" >nul
set "NEWICON=1"
:shortcutdone

netstat -an | findstr /r /c:":%PORT%  *0\.0\.0\.0:0" >nul
if not errorlevel 1 goto busy

if exist "%CF%" goto checksignin
echo Getting things ready. This happens only the first time...
curl.exe -fL --retry 3 --progress-bar -o "%CF%.part" https://github.com/cloudflare/cloudflared/releases/latest/download/cloudflared-windows-amd64.exe
if errorlevel 1 goto nodownload
move /y "%CF%.part" "%CF%" >nul
if errorlevel 1 goto nodownload
echo.

:checksignin
"%CF%" access token --app https://%HOST% >nul 2>nul
if not errorlevel 1 goto ready
echo SIGN IN
echo.
echo Your browser is opening a sign-in page.
echo Enter your email, then the code you get by email.
echo.
echo Waiting for you to sign in...
start "" /b "%CF%" access login https://%HOST% >nul 2>"%SIGNIN%"
set /a TRIES=0
:waitsignin
ping -n 3 127.0.0.1 >nul
"%CF%" access token --app https://%HOST% >nul 2>nul
if not errorlevel 1 goto ready
set /a TRIES+=1
if %TRIES%==7 goto showlink
if %TRIES% geq 120 goto nosignin
goto waitsignin
:showlink
echo.
echo No page in your browser? Copy this whole address into it:
echo.
findstr /b "https" "%SIGNIN%"
echo.
goto waitsignin

:ready
cls
echo NAZAR'S MINECRAFT SERVER
echo.
echo READY TO PLAY
echo.
echo   1. Open Minecraft.
echo   2. Choose Multiplayer.
echo   3. Join the server you saved.
echo      First time? Click Add Server and type this address:  localhost:%PORT%
echo.
if defined NEWICON echo Next time, open Nazar's Minecraft Server on your desktop. It has a rabbit icon.
if defined NEWICON echo.
echo If a line with ERR appears below, the server didn't answer.
echo Try again in a minute. If it still fails, send Nazar a photo of this window.
echo.
echo KEEP THIS WINDOW OPEN while you play.
rem Drop keys pressed earlier, so they can't end the session by accident.
powershell.exe -NoProfile -Command "$Host.UI.RawUI.FlushInputBuffer()" >nul 2>nul
start "" /b cmd /c ""%CF%" access tcp --log-level error --hostname %HOST% --url 127.0.0.1:%PORT% & echo. & echo THE CONNECTION STOPPED. Press Enter, then open this file again."
set /p "X=When you finish, press Enter or close this window."
call :findowner
if /i "%PROGRAM%"=="cloudflared.exe" taskkill /f /pid %OWNER% >nul 2>nul
exit

:findowner
set "OWNER="
set "PROGRAM=unknown"
for /f "tokens=5" %%p in ('netstat -ano ^| findstr /r /c:":%PORT%  *0\.0\.0\.0:0"') do set "OWNER=%%p"
if defined OWNER for /f "tokens=1 delims=," %%n in ('tasklist /fi "PID eq %OWNER%" /fo csv /nh') do set "PROGRAM=%%~n"
goto :eof

:busy
call :findowner
if /i "%PROGRAM%"=="cloudflared.exe" goto connected
echo SOMETHING WENT WRONG
echo.
echo Another program on this computer is using the connection's place (port %PORT%).
echo It is called: %PROGRAM%
echo.
echo If you run your own Minecraft server on this computer, stop it.
echo Then open this file again.
goto end

:connected
echo YOU'RE ALREADY CONNECTED
echo.
echo Open Minecraft and join the server.
echo Keep the other window open while you play. You don't need this one.
goto end

:nodownload
echo.
echo SOMETHING WENT WRONG
echo.
echo The download didn't finish.
echo Check your internet connection and open this file again.
goto end

:nosignin
echo.
echo SOMETHING WENT WRONG
echo.
echo The sign-in didn't finish. Close this window and open the file again.
echo If it happens twice, ask Nazar to check that your email is on the list.

:end
echo.
set /p "X=Press Enter to close this window."
exit
