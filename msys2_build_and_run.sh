#!/bin/bash
#
# OpenPLC_v3 MSYS2 一键编译运行脚本 (Windows 11)
# 使用方法：在 MSYS2 UCRT64 终端中运行: ./msys2_build_and_run.sh
#

set -e  # 遇到错误立即退出

# 颜色定义
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

OPENPLC_DIR="$PWD"
VENV_DIR="$OPENPLC_DIR/.venv"

echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}  OpenPLC_v3 MSYS2 编译安装脚本${NC}"
echo -e "${GREEN}========================================${NC}"
echo ""

# 检查是否在 MSYS2 环境中
if [[ ! "$MSYSTEM" =~ ^(UCRT64|MINGW64)$ ]]; then
    echo -e "${YELLOW}警告: 未检测到支持的 MSYS2 环境 (MINGW64 或 UCRT64)${NC}"
    echo "请在 MSYS2 MINGW64 或 UCRT64 终端中运行此脚本"
    echo "下载地址: https://www.msys2.org/"
    echo "当前检测到的环境: $MSYSTEM"
    read -p "是否继续? (y/n): " -n 1 -r
    echo
    if [[ ! $REPLY =~ ^[Yy]$ ]]; then
        exit 1
    fi
fi

# 确定包前缀
if [ "$MSYSTEM" == "MINGW64" ]; then
    PKG_PREFIX="mingw-w64-x86_64"
    echo "检测到 MINGW64 环境，使用包前缀: $PKG_PREFIX"
elif [ "$MSYSTEM" == "UCRT64" ]; then
    PKG_PREFIX="mingw-w64-ucrt-x86_64"
    echo "检测到 UCRT64 环境，使用包前缀: $PKG_PREFIX"
else
    # 默认为 MINGW64，或者报错
    PKG_PREFIX="mingw-w64-x86_64"
    echo -e "${YELLOW}未知环境 $MSYSTEM，默认使用 MINGW64 包前缀: $PKG_PREFIX${NC}"
fi

# 检查是否在项目根目录
if [ ! -f "install.sh" ]; then
    echo -e "${RED}错误: 请在 OpenPLC_v3 项目根目录中运行此脚本${NC}"
    exit 1
fi

# ============================================
# 1. 安装系统依赖
# ============================================
echo -e "${GREEN}[1/8] 检查并安装系统依赖...${NC}"

# 检查 pacman 是否可用
if ! command -v pacman &> /dev/null; then
    echo -e "${RED}错误: 未找到 pacman，请确保在 MSYS2 环境中运行${NC}"
    exit 1
fi

# 更新包数据库
echo "更新包数据库..."
pacman -Suy --noconfirm

# 安装必要的包
echo "安装编译工具和依赖..."
pacman -S --noconfirm --needed \
    ${PKG_PREFIX}-gcc \
    ${PKG_PREFIX}-cmake \
    ${PKG_PREFIX}-openssl \
    git \
    pkg-config \
    automake \
    autoconf \
    libtool \
    make \
    sqlite3 \
    python3 \
    python3-pip \
    lynx \
    dos2unix

echo -e "${GREEN}[1/8] 系统依赖安装完成${NC}"
echo ""

# ============================================
# 2. 创建 Python 虚拟环境
# ============================================
echo -e "${GREEN}[2/8] 设置 Python 虚拟环境...${NC}"

if [ -d "$VENV_DIR" ]; then
    echo "检测到已有虚拟环境，是否重建? (y/n): "
    read -p "" -n 1 -r
    echo
    if [[ $REPLY =~ ^[Yy]$ ]]; then
        rm -rf "$VENV_DIR"
        python3 -m venv "$VENV_DIR"
    fi
else
    python3 -m venv "$VENV_DIR"
fi

# 激活虚拟环境并安装依赖
echo "安装 Python 依赖..."
source "$VENV_DIR/bin/activate"

python -m pip install --upgrade pip
pip install \
    flask==2.3.3 \
    werkzeug==2.3.7 \
    flask-login==0.6.2 \
    pyserial \
    pymodbus==2.5.3 \
    Flask-WTF==1.2.2 \
    flask_jwt_extended \
    flask_sqlalchemy \
    python-dotenv

echo -e "${GREEN}[2/8] Python 环境设置完成${NC}"
echo ""

# ============================================
# 3. 安装 MatIEC 编译器
# ============================================
echo -e "${GREEN}[3/8] 安装 MatIEC 编译器...${NC}"

cd "$OPENPLC_DIR"

# 检查 Windows 预编译版本是否存在
if [ -d "utils/matiec_src/bin_win32" ] && [ -f "utils/matiec_src/bin_win32/iec2c.exe" ]; then
    echo "复制 MatIEC Windows 预编译版本..."
    cp -v utils/matiec_src/bin_win32/*.* webserver/
    
    # 检查必要的 DLL
    if [ ! -f "webserver/libgcc_s_sjlj-1.dll" ] || [ ! -f "webserver/libstdc++-6.dll" ]; then
        echo -e "${YELLOW}警告: 缺少必要的 DLL 文件${NC}"
        echo "尝试从 MSYS2 环境复制..."
        
        # 从 MSYS2 复制可能的 DLL 位置
        GCC_PATH=$(which gcc)
        GCC_DIR=$(dirname "$GCC_PATH")
        
        if [ -f "$GCC_DIR/../lib/libgcc_s_seh-1.dll" ]; then
            cp -v "$GCC_DIR/../lib/libgcc_s_seh-1.dll" webserver/
        elif [ -f "/ucrt64/bin/libgcc_s_seh-1.dll" ]; then
            cp -v "/ucrt64/bin/libgcc_s_seh-1.dll" webserver/
        elif [ -f "/mingw64/bin/libgcc_s_seh-1.dll" ]; then
            cp -v "/mingw64/bin/libgcc_s_seh-1.dll" webserver/
        fi
        
        if [ -f "$GCC_DIR/../lib/libstdc++-6.dll" ]; then
            cp -v "$GCC_DIR/../lib/libstdc++-6.dll" webserver/
        elif [ -f "/ucrt64/bin/libstdc++-6.dll" ]; then
            cp -v "/ucrt64/bin/libstdc++-6.dll" webserver/
        elif [ -f "/mingw64/bin/libstdc++-6.dll" ]; then
            cp -v "/mingw64/bin/libstdc++-6.dll" webserver/
        fi
    fi
else
    echo -e "${YELLOW}警告: 未找到 Windows 预编译版 MatIEC，尝试编译...${NC}"
    cd utils/matiec_src
    # 修复可能的换行符问题
    find . -type f -name "configure.ac" -exec dos2unix {} +
    find . -type f -name "configure" -exec dos2unix {} +
    find . -type f -name "Makefile.am" -exec dos2unix {} +
    find . -type f -name "*.sh" -exec dos2unix {} +
    
    autoreconf -i
    ./configure
    make
    cp iec2c "$OPENPLC_DIR/webserver/"
    cd "$OPENPLC_DIR"
fi

# 验证 iec2c 是否存在
if [ ! -f "webserver/iec2c.exe" ] && [ ! -f "webserver/iec2c" ]; then
    echo -e "${RED}错误: MatIEC 编译器安装失败${NC}"
    exit 1
fi

echo -e "${GREEN}[3/8] MatIEC 编译器安装完成${NC}"
echo ""

# ============================================
# 4. 编译 ST Optimizer
# ============================================
echo -e "${GREEN}[4/8] 编译 ST Optimizer...${NC}"

cd "$OPENPLC_DIR/utils/st_optimizer_src"
g++ -O2 st_optimizer.cpp -o "$OPENPLC_DIR/webserver/st_optimizer.exe"

if [ ! -f "$OPENPLC_DIR/webserver/st_optimizer.exe" ]; then
    echo -e "${RED}错误: ST Optimizer 编译失败${NC}"
    exit 1
fi

echo -e "${GREEN}[4/8] ST Optimizer 编译完成${NC}"
echo ""

# ============================================
# 5. 编译 Glue Generator
# ============================================
echo -e "${GREEN}[5/8] 编译 Glue Generator...${NC}"

cd "$OPENPLC_DIR/utils/glue_generator_src"
g++ -std=c++11 -O2 glue_generator.cpp -o "$OPENPLC_DIR/webserver/core/glue_generator.exe"

if [ ! -f "$OPENPLC_DIR/webserver/core/glue_generator.exe" ]; then
    echo -e "${RED}错误: Glue Generator 编译失败${NC}"
    exit 1
fi

echo -e "${GREEN}[5/8] Glue Generator 编译完成${NC}"
echo ""

# ============================================
# 6. 安装 libmodbus
# ============================================
echo -e "${GREEN}[6/8] 编译安装 libmodbus...${NC}"

cd "$OPENPLC_DIR/utils/libmodbus_src"

# 清理之前的构建
if [ -f "Makefile" ]; then
    make clean || true
fi

# 生成配置并编译
# 修复可能的换行符问题
find . -type f -name "configure.ac" -exec dos2unix {} +
find . -type f -name "configure" -exec dos2unix {} +
find . -type f -name "Makefile.am" -exec dos2unix {} +
find . -type f -name "*.sh" -exec dos2unix {} +

# 修复 MinGW/MSYS2 下 _errno 与 errno 宏冲突 (modbus.c line ~2156)
echo "修复 libmodbus _errno 变量名冲突..."
sed -i 's/int _errno = errno;/int saved_errno = errno;/g' src/modbus.c
sed -i 's/errno = _errno;/errno = saved_errno;/g' src/modbus.c

./autogen.sh
./configure --prefix=/usr
make
make install

# 复制头文件到标准位置（为了兼容性）
if [ -d "/usr/include/modbus" ]; then
    cp -v /usr/include/modbus/*.h /usr/include/ 2>/dev/null || true
fi

# 复制 DLL 到 webserver/core
echo "复制 libmodbus DLL..."
if [ -f "/usr/bin/libmodbus.dll" ]; then
    cp -v /usr/bin/libmodbus.dll "$OPENPLC_DIR/webserver/core/"
elif [ -f "/ucrt64/bin/libmodbus-5.dll" ]; then
    cp -v /ucrt64/bin/libmodbus-5.dll "$OPENPLC_DIR/webserver/core/"
elif [ -f "/mingw64/bin/libmodbus-5.dll" ]; then
    cp -v /mingw64/bin/libmodbus-5.dll "$OPENPLC_DIR/webserver/core/"
fi

cd "$OPENPLC_DIR"
echo -e "${GREEN}[6/8] libmodbus 安装完成${NC}"
echo ""

# ============================================
# 7. 安装 Snap7 库
# ============================================
echo -e "${GREEN}[7/8] 安装 Snap7 库...${NC}"

# 检查预编译的 Windows 版本
if [ -d "utils/snap7_src/build/bin/win64" ]; then
    echo "复制 Snap7 Windows 预编译版本..."
    cp -v utils/snap7_src/build/bin/win64/snap7.dll webserver/core/ 2>/dev/null || true
    cp -v utils/snap7_src/build/bin/win64/snap7.lib webserver/core/ 2>/dev/null || true
fi

# 尝试编译 Snap7
cd "$OPENPLC_DIR/utils/snap7_src/build/unix"
if [ -f "Makefile" ]; then
    make clean 2>/dev/null || true
    make -j4
    
    # 复制编译结果
    if [ -f "../bin/libsnap7.so" ]; then
        cp -v ../bin/libsnap7.so "$OPENPLC_DIR/webserver/core/"
    fi
    if [ -f "../bin/libsnap7.dll" ]; then
        cp -v ../bin/libsnap7.dll "$OPENPLC_DIR/webserver/core/"
    fi
fi

cd "$OPENPLC_DIR"
echo -e "${GREEN}[7/8] Snap7 库安装完成${NC}"
echo ""

# ============================================
# 8. 初始化配置
# ============================================
echo -e "${GREEN}[8/8] 初始化 OpenPLC 配置...${NC}"

cd "$OPENPLC_DIR/webserver/scripts"

# 设置硬件层为空白（Windows）
./change_hardware_layer.sh blank

# 编译空程序作为默认程序
./compile_program.sh blank_program.st

cd "$OPENPLC_DIR"

# 创建启动脚本
cat > "$OPENPLC_DIR/start_openplc.sh" << 'EOF'
#!/bin/bash
# OpenPLC 启动脚本

cd "$(dirname "$0")"
OPENPLC_DIR="$PWD"

echo "========================================"
echo "  Starting OpenPLC Runtime"
echo "========================================"
echo ""

# 检查虚拟环境
if [ ! -d "$OPENPLC_DIR/.venv" ]; then
    echo "Error: Virtual environment not found. Please run build script first."
    exit 1
fi

# 激活虚拟环境并启动
source "$OPENPLC_DIR/.venv/bin/activate"
cd "$OPENPLC_DIR/webserver"

python3 webserver.py
EOF

chmod a+x "$OPENPLC_DIR/start_openplc.sh"

# 创建 Windows 批处理文件（方便双击运行）
cat > "$OPENPLC_DIR/start_openplc.bat" << 'EOF'
@echo off
chcp 65001 >nul
title OpenPLC Runtime

echo ========================================
echo   Starting OpenPLC Runtime
echo ========================================
echo.

REM 尝试查找 MSYS2 安装路径
if exist "C:\msys64\msys2.exe" (
    set MSYS2_PATH=C:\msys64
) else if exist "C:\msys2\msys2.exe" (
    set MSYS2_PATH=C:\msys2
) else (
    echo Error: MSYS2 not found. Please install MSYS2 first.
    pause
    exit /b 1
)

REM 检测 MSYS2 环境并启动
if exist "%MSYS2_PATH%\mingw64.exe" (
    echo Using MINGW64 environment...
    "%MSYS2_PATH%\mingw64.exe" -c "cd '%CD%' && ./start_openplc.sh"
) else if exist "%MSYS2_PATH%\ucrt64.exe" (
    echo Using UCRT64 environment...
    "%MSYS2_PATH%\ucrt64.exe" -c "cd '%CD%' && ./start_openplc.sh"
) else (
    echo Error: No suitable MSYS2 environment found (mingw64 or ucrt64).
    pause
    exit /b 1
)

pause
EOF

echo -e "${GREEN}[8/8] OpenPLC 配置完成${NC}"
echo ""

# ============================================
# 完成
# ============================================
echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}  OpenPLC_v3 安装完成!${NC}"
echo -e "${GREEN}========================================${NC}"
echo ""
echo "安装摘要:"
echo "  - 项目目录: $OPENPLC_DIR"
echo "  - Python 虚拟环境: $VENV_DIR"
echo "  - 启动脚本: start_openplc.sh"
echo "  - Windows 批处理: start_openplc.bat"
echo ""
echo "使用方法:"
echo "  1. 在 MSYS2 终端中: ./start_openplc.sh"
echo "  2. 或直接双击: start_openplc.bat"
echo ""
echo "访问地址:"
echo "  - Web 界面: http://localhost:8080"
echo "  - 默认用户名: openplc"
echo "  - 默认密码: openplc"
echo ""

# 询问是否立即启动
read -p "是否立即启动 OpenPLC? (y/n): " -n 1 -r
echo
if [[ $REPLY =~ ^[Yy]$ ]]; then
    echo ""
    echo "正在启动 OpenPLC..."
    "$OPENPLC_DIR/start_openplc.sh"
fi
