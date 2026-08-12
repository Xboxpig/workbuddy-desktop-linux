# WorkBuddy AI for Linux

这是将 macOS x64 版 WorkBuddy AI 转为 Linux 可运行 Electron 应用的非官方本地构建工具，可生成 `.deb`、`.rpm`、pacman 与 AppImage 包。

本仓库不分发 WorkBuddy。请自行提供已获授权的 DMG，所有转换均在本机完成。

## 效果图

WorkBuddy AI 5.3.11 在 Linux 本地构建运行：

![WorkBuddy AI 在 Linux 上运行](assets/workbuddy-ai-linux-screenshot.png)

## 已验证版本

已使用 `WorkBuddy-darwin-x64-5.3.11.35467229-79b170a5.dmg` 验证：

- WorkBuddy AI `5.3.11`
- Electron `37.10.3`
- Linux x86_64
- 内置 WorkBuddy CLI、`better-sqlite3`、`node-pty` 和 ripgrep 已适配 Linux

原项目的 Codex 更新管理器不会被打入本项目。WorkBuddy 没有与其兼容的公开 DMG 更新地址，更新仍由 WorkBuddy 自身流程控制。

## 构建和运行

主机需要：`python3`、`7z`/`7zz`、`curl`、`unzip`、`tar`、`flock`、`node`、`npm`、`npx`、C++ 编译器、`make` 与 `ripgrep`。

```bash
git clone https://github.com/Xboxpig/workbuddy-desktop-linux.git
cd workbuddy-desktop-linux
./install.sh /path/to/WorkBuddy-darwin-x64.dmg
./workbuddy-ai-app/start.sh
```

也可使用 Make：

```bash
make build-app DMG=/path/to/WorkBuddy-darwin-x64.dmg
make run-app
```

不传入路径时，安装器会使用仓库根目录的 `WorkBuddy.dmg`（该文件已被 Git 忽略）。

## 打包

先生成应用，再构建对应发行版的软件包：

```bash
make deb
make rpm
make pacman
make appimage
```

Arch/Manjaro 示例：

```bash
make pacman PACKAGE_VERSION=5.3.11.2
sudo pacman -U dist/workbuddy-ai-5.3.11.2-1-x86_64.pkg.tar.zst
```

原生包会安装到 `/opt/workbuddy-ai`，提供 `/usr/bin/workbuddy-ai` 与 `workbuddy-ai.desktop` 桌面入口。

## 重要说明

- 当前仅支持已验证的 WorkBuddy macOS x64 应用布局。
- WorkBuddy 主进程会从 `resources/app.asar.unpacked/cli/product.json` 读取配置；不要把 CLI 重新塞回 `app.asar`。
- npm 依赖使用 `https://registry.npmmirror.com`，Linux Electron 使用 `https://npmmirror.com/mirrors/electron/`。Electron 37 headers 在常见国内镜像上为 404，因此使用官方 artifacts 地址。
- 若窗口没有显示，可执行 `./workbuddy-ai-app/start.sh --disable-gpu`，并检查 `~/.workbuddy-ai/logs/startup/`。

## 许可证与商标

MIT 许可证仅适用于本仓库的封装与打包代码。WorkBuddy AI 的服务、名称和二进制文件归其各自权利人所有，使用时请遵守其适用条款。
