@echo off
title Install Alice
if not exist "%~dp0Setup\Install.ps1" (
  echo.
  echo  Please unpack the whole zip first: right-click it and choose "Extract All".
  echo  Then open the new folder and double-click "Install Alice" there.
  echo.
  pause
  exit /b 1
)
start "" powershell.exe -NoProfile -STA -WindowStyle Hidden -ExecutionPolicy Bypass -File "%~dp0Setup\Install.ps1"
