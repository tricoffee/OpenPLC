#!/bin/bash
#
# OpenPLC_v3 MSYS2 编译脚本 (仅编译，不运行)
# 使用方法：./msys2_build_only.sh
#

set -e

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

OPENPLC_DIR="$PWD"
VENV_DIR="$OPENPLC_DIR/.venv"

echo -e "${GREEN}OpenPLC_v3 MSYS2 编译脚本${NC}"
echo ""

# 检查是否在 MSYS2 环境中
if [[ ! "$MSYSTEM" =~ ^(UCRT64|MINGW64)$ ]]; then
    echo -e "${YELLOW}警告: 未检测到支持的 MSYS2 环境 (MINGW64 或 UCRT64)${NC}"
    echo "请在 MSYS2 MINGW64 或 UCRT64 终端中运行此脚本"
    exit 1
fi

# 确定包前缀
if [ "$MSYSTEM" == "MINGW64" ]; then
    PKG_PREFIX="mingw-w64-x86_64"
    echo "检测到 MINGW64 环境，使用包前缀: $PKG_PREFIX"
else
    PKG_PREFIX="mingw-w64-ucrt-x86_64"
    echo "检测到 UCRT64 环境，使用包前缀: $PKG_PREFIX"
fi

# 检查环境
if [ ! -f "install.sh" ]; then
    echo -e "${RED}错误: 请在 OpenPLC_v3 项目根目录中运行此脚本${NC}"
    exit 1
fi

# 1. 安装依赖
echo -e "${GREEN}[1/5] 安装依赖...${NC}"
pacman -Suy --noconfirm
pacman -S --noconfirm --needed \
    ${PKG_PREFIX}-gcc \
    git pkg-config automake autoconf libtool make \
    sqlite3 python3 lynx dos2unix

# 2. Python 环境
echo -e "${GREEN}[2/5] 设置 Python 环境...${NC}"
if [ ! -d "$VENV_DIR" ]; then
    python3 -m venv "$VENV_DIR"
fi
source "$VENV_DIR/bin/activate"
python -m pip install --upgrade pip
pip install flask==2.3.3 werkzeug==2.3.7 flask-login==0.6.2 pyserial \
    pymodbus==2.5.3 Flask-WTF==1.2.2 flask_jwt_extended flask_sqlalchemy python-dotenv

# 3. MatIEC
echo -e "${GREEN}[3/5] 安装 MatIEC...${NC}"
cp -v utils/matiec_src/bin_win32/*.* webserver/ 2>/dev/null || {
    echo "编译 MatIEC..."
    cd utils/matiec_src
    
    # 修复可能的换行符问题
    find . -type f -name "configure.ac" -exec dos2unix {} +
    find . -type f -name "configure" -exec dos2unix {} +
    find . -type f -name "Makefile.am" -exec dos2unix {} +
    find . -type f -name "*.sh" -exec dos2unix {} +

    autoreconf -i && ./configure && make
    cp iec2c "$OPENPLC_DIR/webserver/"
    cd "$OPENPLC_DIR"
}

# 复制必要的 DLL
# 尝试从 MSYS2 环境复制
if [ -f "/ucrt64/bin/libgcc_s_seh-1.dll" ]; then
    cp -v "/ucrt64/bin/libgcc_s_seh-1.dll" webserver/
elif [ -f "/mingw64/bin/libgcc_s_seh-1.dll" ]; then
    cp -v "/mingw64/bin/libgcc_s_seh-1.dll" webserver/
fi

if [ -f "/ucrt64/bin/libstdc++-6.dll" ]; then
    cp -v "/ucrt64/bin/libstdc++-6.dll" webserver/
elif [ -f "/mingw64/bin/libstdc++-6.dll" ]; then
    cp -v "/mingw64/bin/libstdc++-6.dll" webserver/
fi

# 4. 编译工具
echo -e "${GREEN}[4/5] 编译工具...${NC}"
cd utils/st_optimizer_src
g++ -O2 st_optimizer.cpp -o "$OPENPLC_DIR/webserver/st_optimizer.exe"
cd ../glue_generator_src
g++ -std=c++11 -O2 glue_generator.cpp -o "$OPENPLC_DIR/webserver/core/glue_generator.exe"
cd "$OPENPLC_DIR"

# 5. libmodbus
echo -e "${GREEN}[5/5] 安装 libmodbus...${NC}"
cd utils/libmodbus_src
[ -f "Makefile" ] && make clean || true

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
make && make install
cd "$OPENPLC_DIR"

# 复制 Snap7
if [ -d "utils/snap7_src/build/bin/win64" ]; then
    cp -v utils/snap7_src/build/bin/win64/snap7.dll webserver/core/ 2>/dev/null || true
fi

# 初始化配置
cd webserver/scripts
./change_hardware_layer.sh blank
./compile_program.sh blank_program.st
cd "$OPENPLC_DIR"

# 创建启动脚本
cat > start_openplc.sh << 'EOF'
#!/bin/bash
cd "$(dirname "$0")"
source .venv/bin/activate
cd webserver && python3 webserver.py
EOF
chmod a+x start_openplc.sh

echo ""
echo -e "${GREEN}编译完成!${NC}"
echo "运行 ./start_openplc.sh 启动 OpenPLC"
