@echo off
rem Wii Native - double-click this.
rem Runs the launcher next to it: a list of Wii games that run natively on the PC.
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0WiiNative.ps1" %*
if errorlevel 1 pause
