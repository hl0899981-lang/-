@echo off
:: start.bat - CPA备考本地网页版 一键启动（含诊断）
chcp 65001 >nul

echo ===============================================
echo    CPA备考本地网页版 v1.0.1
echo    启动诊断 + 静态服务
echo ===============================================
echo.

:: === 步骤1: 环境检测 ===
echo [1/4] 检测运行环境...

:: Python检测
where python >nul 2>&1
if %errorlevel% neq 0 (
    echo [错误] 未检测到 Python，请先安装 Python 3.x
    echo        下载地址: https://www.python.org/downloads/
    pause
    exit /b 1
)
for /f "tokens=2 delims= " %%v in ('python --version 2^>^&1') do echo     Python: %%v

:: === 步骤2: 文件完整性检测 ===
echo [2/4] 检测关键文件完整性...

set MISSING_FILES=
if not exist "index.html" (set MISSING_FILES=%MISSING_FILES% index.html)
if not exist "js\app.js" (set MISSING_FILES=%MISSING_FILES% js\app.js)
if not exist "js\storage.js" (set MISSING_FILES=%MISSING_FILES% js\storage.js)
if not exist "js\ui-components.js" (set MISSING_FILES=%MISSING_FILES% js\ui-components.js)
if not exist "css\app.css" (set MISSING_FILES=%MISSING_FILES% css\app.css)
if not exist "data\subjects.js" (set MISSING_FILES=%MISSING_FILES% data\subjects.js)
if not exist "data\strategy-guide.js" (set MISSING_FILES=%MISSING_FILES% data\strategy-guide.js)
if not exist "data\cai-guan\chapters.js" (set MISSING_FILES=%MISSING_FILES% data\cai-guan\chapters.js)
if not exist "data\cai-guan\knowledge.js" (set MISSING_FILES=%MISSING_FILES% data\cai-guan\knowledge.js)
if not exist "data\zhan-lue\chapters.js" (set MISSING_FILES=%MISSING_FILES% data\zhan-lue\chapters.js)
if not exist "data\zhan-lue\knowledge.js" (set MISSING_FILES=%MISSING_FILES% data\zhan-lue\knowledge.js)

if not "%MISSING_FILES%"=="" (
    echo [警告] 以下文件缺失:%MISSING_FILES%
    echo         部分功能可能不可用
) else (
    echo     核心文件完整 ✓
)

:: === 步骤3: 启动服务器 ===
echo [3/4] 启动本地服务器...

:: 检查8080端口是否被占用
netstat -ano | findstr ":8080 " | findstr "LISTENING" >nul 2>&1
if %errorlevel% equ 0 (
    echo [提示] 端口 8080 已被占用，可能是之前的服务器未关闭
    echo        将使用默认浏览器打开已有服务
    start http://localhost:8080
    pause
    exit /b 0
)

echo     服务器启动中: http://localhost:8080
echo     (停止服务器请按 Ctrl+C)
echo.

:: === 步骤4: 打开浏览器 ===
echo [4/4] 打开浏览器...
start http://localhost:8080

echo ===============================================
echo    ✓ 服务已启动！
echo    → 浏览器地址: http://localhost:8080
echo    → 按 F12 打开开发者工具查看诊断信息
echo    → 控制台输入 __CPA_DIAG__.checkData() 检查数据
echo ===============================================
echo.

python -m http.server 8080
pause
