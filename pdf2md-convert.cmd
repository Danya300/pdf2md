@echo off
rem Drag & drop a PDF onto this file to convert it to Markdown.
setlocal
if "%~1"=="" (
  echo Usage: drag a PDF file onto this .cmd, or
  echo   pdf2md-convert.cmd "C:\path\input.pdf" "C:\path\output.md"
  pause
  exit /b 1
)
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0convert.ps1" %*
if errorlevel 1 pause
endlocal
