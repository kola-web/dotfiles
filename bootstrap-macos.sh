#!/usr/bin/env bash
# macOS / Linux: 用 stow 按白名单链接，避免把 windows/fonts 等辅助目录撒进 $HOME
# 用法: ./bootstrap-macos.sh [-n|--dry-run] [-D|--delete]
set -euo pipefail

cd "$(dirname "${BASH_SOURCE[0]}")"

DRY=""
DELETE=""
for arg in "$@"; do
  case "$arg" in
    -n|--dry-run) DRY="-n" ;;
    -D|--delete)  DELETE="-D" ;;
    *) echo "unknown arg: $arg" >&2; exit 1 ;;
  esac
done

command -v stow >/dev/null || { echo "需要 stow: brew install stow" >&2; exit 1; }

# 跨平台通用
common=(zsh fish tmux nushell git lazygit gitui starship alacritty kitty wezterm
        ghostty zellij yazi ranger joshuto mpv neovide nvim)

# 仅 macOS
mac_only=(yabai skhd sketchybar karabiner)

packages=("${common[@]}")
if [[ "$(uname -s)" == "Darwin" ]]; then
  packages+=("${mac_only[@]}")
fi

# 只链接真实存在的包
existing=()
for p in "${packages[@]}"; do
  [[ -d "$p" ]] && existing+=("$p") || echo "skip (no package): $p"
done

echo "链接: ${existing[*]}"
stow ${DRY} ${DELETE} -t "$HOME" "${existing[@]}"

# 字体/Windows 专属包不参与 stow：
#   fonts      -> brew install --cask font-xxx
#   windows/autohotkey/glzr/kanata/winMerge/vscode -> windows.ps1
