# kola dotfiles

macOS / Windows 双端配置。仓库里每个顶层目录是一个「包」，内部按 `.config/<app>` 或 home 相对路径组织。

- **macOS / Linux**：`stow` 符号链接
- **Windows**：`windows.ps1` 脚本（目录用 Junction，文件用 SymbolicLink）

## 安装

```bash
git clone --recurse-submodules https://github.com/kola-web/dotfiles.git ~/dotfiles
```

克隆路径不必是 `~/dotfiles`，脚本都按自身位置解析，不依赖仓库目录名。

### macOS

```bash
brew install stow
cd ~/dotfiles
./bootstrap-macos.sh -n     # 先 dry-run 看会链接什么
./bootstrap-macos.sh        # 实际链接
./bootstrap-macos.sh -D     # 全部取消链接
```

不要把 `stow */` 当默认做法：`windows`、`autohotkey`、`vscode`、`winMerge`
这些包的顶层是普通文件，`stow */` 会把 `link.ps1` 之类直接撒到 `$HOME`。
`bootstrap-macos.sh` 用的是显式白名单，并且只在 macOS 上链接 `yabai/skhd/sketchybar/karabiner`。

单独链接某一个包仍然可以：`stow -t ~ zsh`。

### Windows

```powershell
cd ~/dotfiles
./windows.ps1
```

要求 PowerShell 7。目录链接用 Junction，不需要管理员权限；`.gitconfig`、`Profile.ps1`
这类**文件链接**需要开启「设置 → 系统 → 开发者选项 → 开发者模式」，否则请以管理员身份运行。

脚本行为：

- 目标已存在且是旧链接 → 重建
- 目标已存在且是真实文件/目录 → 改名备份为 `*.bak-<时间戳>`，**不会删除**
- 源不存在 → 跳过并告警
- 生成前先探测能否创建链接，不能就不动已有的旧链接（避免先删后建失败）
- 判定以「结果是否存在链接」为准，不依赖 cmdlet 的返回值

## Windows Terminal

`windowsterminal/settings.json` 链接到
`%LOCALAPPDATA%\Packages\Microsoft.WindowsTerminal_8wekyb3d8bbwe\LocalState\settings.json`（Store 版）。

注意：在 WT 界面里改设置并保存时，它会把 settings.json 重写成普通文件，顶掉符号链接。
这时在 PowerShell 里跑一次：

```powershell
wt-sync
```

它会把当前设置复制回 `windowsterminal/settings.json`、重建链接；建不成链接会自动还原原文件，不会丢配置。
改完记得 `git commit`。

非 Store 版路径是 `%LOCALAPPDATA%\Microsoft\Windows Terminal\settings.json`，
在 `windows/link.ps1` 里取消对应注释即可。

## 依赖的外部文件（不入库）

| 文件 | 用途 |
|---|---|
| `~/api-key.ps1` | `Profile.ps1` 开头 dot-source 的私有环境变量 / 密钥 |
| `~/.gitconfig.local` | 机器私有 git 配置（私有源凭据、其它邮箱等），由 `.gitconfig` 的 `[include]` 引入 |

`.gitignore` 已忽略 `api-key.ps1`、`*.local.conf`。

## 配置归属

| 位置 | 说明 |
|---|---|
| `starship/.config/starship.toml` | 双端**共用**的 starship 主题，放在默认路径，不设 `STARSHIP_CONFIG` |
| `windowsterminal/settings.json` | Windows Terminal 设置；界面改完用 `wt-sync` 收回仓库 |
| `windows/winget-pkgs.json` | Windows 软件清单，`winget import` 用；不要提交 `.bak-*` 和 `wingetList.txt` |

## 子模块

```bash
git submodule update --init --recursive
```

目前只保留 `ranger/.config/ranger/plugins/ranger-zoxide`；`iterm`、`sketchybar`、
`alacritty` 三个无效条目已从 `.gitmodules` 移除。
