# OpenPLC_v3 MSYS2 编译安装指南 (Windows 11)

## 快速开始

### 运行环境选择
本脚本支持以下两种 MSYS2 环境：
1. **MINGW64**（推荐）：使用 `mingw-w64-x86_64` 工具链
2. **UCRT64**：使用 `mingw-w64-ucrt-x86_64` 工具链

请打开对应的 MSYS2 终端（MINGW64 或 UCRT64）运行脚本。

### 方法一：一键编译并运行

```bash
# 在 MSYS2 MINGW64 或 UCRT64 终端中
cd /c/HeLHDev/CPPQt/OpenPLC_v3
./msys2_build_and_run.sh
```

### 方法二：仅编译

```bash
./msys2_build_only.sh
```

### 方法三：手动运行

```bash
# 编译完成后
./start_openplc.sh
```

## 安装前准备

### 1. 安装 MSYS2

1. 下载 MSYS2 安装程序：https://www.msys2.org/
2. 运行安装程序，建议安装到 `C:\msys64`
3. 安装完成后，打开 **MSYS2 MINGW64** 或 **MSYS2 UCRT64** 终端

### 2. 首次启动 MSYS2

```bash
# 更新包数据库
pacman -Suy

# 关闭终端后重新打开，再次更新
pacman -Suy
```

## 脚本说明

| 脚本 | 用途 |
|------|------|
| `msys2_build_and_run.sh` | 完整安装并询问是否立即运行 |
| `msys2_build_only.sh` | 仅编译安装，不运行 |
| `start_openplc.sh` | 启动 OpenPLC（编译后使用） |
| `start_openplc.bat` | Windows 批处理文件，可双击运行 |

## 编译后的目录结构

```
OpenPLC_v3/
├── .venv/                  # Python 虚拟环境
├── webserver/
│   ├── iec2c.exe          # MatIEC 编译器
│   ├── st_optimizer.exe   # ST 优化器
│   ├── libgcc_s_seh-1.dll # GCC 运行时库
│   ├── libstdc++-6.dll    # C++ 标准库
│   └── core/
│       ├── glue_generator.exe
│       └── snap7.dll
├── start_openplc.sh       # 启动脚本
└── start_openplc.bat      # Windows 批处理
```

## 访问 OpenPLC

编译完成后，访问：
- **URL**: http://localhost:8080
- **用户名**: openplc
- **密码**: openplc

## 常见问题

### 1. "command not found: pacman"

确保在 **MSYS2** 终端（MINGW64 或 UCRT64）中运行，不是 Windows CMD 或 PowerShell。

### 2. 缺少 DLL 错误

如果运行时报错缺少 DLL，尝试手动复制（根据使用的环境选择路径）：

```bash
# MINGW64 环境
cp /mingw64/bin/libgcc_s_seh-1.dll webserver/
cp /mingw64/bin/libstdc++-6.dll webserver/
cp /mingw64/bin/libwinpthread-1.dll webserver/

# UCRT64 环境
cp /ucrt64/bin/libgcc_s_seh-1.dll webserver/
cp /ucrt64/bin/libstdc++-6.dll webserver/
cp /ucrt64/bin/libwinpthread-1.dll webserver/
```

### 3. Python 模块导入错误

确保虚拟环境已激活：

```bash
source .venv/bin/activate
python -c "import flask; print(flask.__version__)"
```

### 4. 端口被占用

修改 `webserver/webserver.py` 中的端口：

```python
app.run(threaded=True, host='0.0.0.0', port=8080)  # 修改 port
```

### 5. 编译 libmodbus 失败

尝试手动安装：

```bash
cd utils/libmodbus_src
./autogen.sh
./configure --prefix=/usr
make
make install
```

## 更新 OpenPLC

```bash
# 拉取最新代码
git pull

# 重新编译
./msys2_build_only.sh
```

## 卸载

```bash
# 删除虚拟环境
rm -rf .venv

# 删除编译生成的文件
rm -f webserver/*.exe webserver/*.dll
rm -f webserver/core/*.exe webserver/core/*.dll
rm -f start_openplc.sh start_openplc.bat

# 恢复原始状态
git checkout -- webserver/
```

## 技术支持

- OpenPLC 官方文档：https://openplcproject.com/
- GitHub Issues：https://github.com/thiagoralves/OpenPLC_v3/issues
- MSYS2 文档：https://www.msys2.org/docs/
