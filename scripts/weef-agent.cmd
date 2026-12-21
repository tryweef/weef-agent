@echo off
rem Weef launcher for Claude Code on Windows.
rem
rem Claude starts this file as an MCP server over stdio (see .mcp.json). Weef Agent itself (WeefAgent.exe) ships inside
rem the Weef app, so this file only finds the installed Weef and runs its WeefAgent.exe. It needs nothing but Windows:
rem   - it never reads or changes stdin or stdout: WeefAgent.exe inherits them, so Claude talks to it directly;
rem   - it does not download, install or write anything, and makes no network calls;
rem   - it does not open Weef (Weef Agent connects to a Weef that is already open).
rem If Weef is not installed it prints one short message on stderr and stops.
rem
rem Where Weef is looked for, in this order:
rem   1. the install location Weef's installer records in the registry (HKCU, then HKLM), which covers a custom folder;
rem   2. the default per-user folder, %LOCALAPPDATA%\Programs\Weef;
rem   3. %ProgramFiles%\Weef.
rem In each one, the agent is resources\WeefAgent.exe.
rem
rem Single-line commands on purpose: a folder name such as "Program Files (x86)" would break a parenthesized block.
setlocal EnableExtensions DisableDelayedExpansion

rem The key the Weef installer writes: Software\<id>, with InstallLocation inside.
set "WEEF_KEY=Software\40af2b2f-2641-507e-9f96-450ce0f56e9e"
set "WEEF_AGENT="

set "WEEF_HIVE=HKCU"
call :from_registry
if not defined WEEF_AGENT set "WEEF_HIVE=HKLM"
if not defined WEEF_AGENT call :from_registry
if not defined WEEF_AGENT if defined LOCALAPPDATA set "WEEF_DIR=%LOCALAPPDATA%\Programs\Weef"
if not defined WEEF_AGENT if defined LOCALAPPDATA call :check
if not defined WEEF_AGENT if defined ProgramFiles set "WEEF_DIR=%ProgramFiles%\Weef"
if not defined WEEF_AGENT if defined ProgramFiles call :check
if not defined WEEF_AGENT goto :not_installed

rem No redirection: the agent gets this process's stdin, stdout and stderr as they are.
"%WEEF_AGENT%" %*
exit /b %ERRORLEVEL%

:from_registry
set "WEEF_DIR="
for /f "tokens=1,2,*" %%A in ('reg query "%WEEF_HIVE%\%WEEF_KEY%" /v InstallLocation 2^>nul') do if /i "%%A"=="InstallLocation" set "WEEF_DIR=%%C"
if defined WEEF_DIR call :check
exit /b 0

:check
if exist "%WEEF_DIR%\resources\WeefAgent.exe" set "WEEF_AGENT=%WEEF_DIR%\resources\WeefAgent.exe"
exit /b 0

:not_installed
echo Weef is not installed on this PC yet. Weef Agent works with the Weef app: get it at https://weef.gg, install it and open it, then restart Claude Code or run /mcp and reconnect. 1>&2
exit /b 1
