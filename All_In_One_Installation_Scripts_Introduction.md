已完成！我为你创建了以下文件：

## 创建的文件

| 文件 | 说明 |
|------|------|
| `msys2_build_and_run.sh` | **完整一键脚本** - 编译+运行 |
| `msys2_build_only.sh` | **仅编译脚本** - 不自动运行 |
| `MSYS2_BUILD_README.md` | 详细使用说明文档 |

---

## 使用方法

### 1. 安装 MSYS2
- 下载地址：https://www.msys2.org/
- 安装后打开 **MSYS2 UCRT64** 终端

### 2. 一键编译运行

```bash
cd /c/HeLHDev/CPPQt/OpenPLC_v3
./msys2_build_and_run.sh
```

### 3. 或分步执行

```bash
# 仅编译
./msys2_build_only.sh

# 之后手动启动
./start_openplc.sh
```

---

## 脚本功能说明

### `msys2_build_and_run.sh` 会执行：
1. ✅ 检查 MSYS2 环境
2. ✅ 安装系统依赖 (gcc, make, python3 等)
3. ✅ 创建 Python 虚拟环境并安装依赖
4. ✅ 安装 MatIEC 编译器 (使用预编译 Windows 版本)
5. ✅ 编译 ST Optimizer
6. ✅ 编译 Glue Generator
7. ✅ 编译安装 libmodbus
8. ✅ 安装 Snap7 库
9. ✅ 初始化 OpenPLC 配置
10. ✅ 创建启动脚本 (`.sh` 和 `.bat`)
11. ✅ 询问是否立即启动

### 生成的启动方式：
| 方式 | 命令/操作 |
|------|----------|
| MSYS2 终端 | `./start_openplc.sh` |
| Windows 双击 | `start_openplc.bat` |

---

## 访问地址

```
URL: http://localhost:8080
用户名: openplc
密码: openplc
```

> **注意**：首次编译可能需要 10-20 分钟，取决于网络速度和电脑性能。脚本会自动处理所有依赖和配置。