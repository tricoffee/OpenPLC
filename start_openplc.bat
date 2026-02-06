@echo off
chcp 65001 >nul
title OpenPLC Runtime

echo ========================================
echo   Starting OpenPLC Runtime
echo ========================================
echo.
echo Web Interface: http://localhost:8080
echo Username: openplc
echo Password: openplc
echo.

REM 获取当前脚本所在目录
set "SCRIPT_DIR=%~dp0"

REM 尝试查找 MSYS2 安装路径
if exist "C:\msys64\msys2_shell.cmd" (
    set "MSYS2_PATH=C:\msys64"
) else if exist "C:\msys2\msys2_shell.cmd" (
    set "MSYS2_PATH=C:\msys2"
) else if exist "D:\msys64\msys2_shell.cmd" (
    set "MSYS2_PATH=D:\msys64"
) else (
    echo [ERROR] MSYS2 not found!
    echo Please install MSYS2 from: https://www.msys2.org/
    pause
    exit /b 1
)

echo Found MSYS2 at: %MSYS2_PATH%
echo.

REM 使用 msys2_shell.cmd 以 MINGW64 环境启动
"%MSYS2_PATH%\msys2_shell.cmd" -mingw64 -defterm -no-start -where "%SCRIPT_DIR%" -c "./start_openplc.sh"

pause
