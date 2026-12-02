@echo off
rem claudeoffice for Windows 10 and 11: double-click this file. It downloads and runs windows\install.ps1 from the repository.
powershell.exe -NoProfile -ExecutionPolicy Bypass -Command "irm https://raw.githubusercontent.com/eoqferraz/claudeoffice/main/windows/install.ps1 | iex"
if errorlevel 1 pause
