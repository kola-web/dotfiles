#Requires -Version 7
# 创建 dotfiles 符号链接。
# - 目录使用 Junction（不需要管理员权限）
# - 文件使用 SymbolicLink（需要开发者模式，或以管理员运行）
# - 已存在的真实文件/目录会被改名备份为 *.bak-<时间戳>，绝不删除

$repo = $PSScriptRoot | Split-Path -Parent
if (-not (Test-Path -LiteralPath (Join-Path $repo '.git'))) {
  throw "找不到仓库根目录：$repo"
}

# 目标 => 源（相对 $repo）
$links = [ordered]@{
  # shell / prompt
  $PROFILE                                                     = 'windows\Profile.ps1'
  "$HOME\.config\starship.toml"                                = 'starship\.config\starship.toml'

  # git
  "$HOME\.gitconfig"                                           = 'git\.gitconfig'
  "$HOME\.gitconfig-wsl"                                       = 'git\.gitconfig-wsl'
  "$HOME\.inputrc"                                             = 'git\.inputrc'

  # TUI / 编辑器
  "$HOME\AppData\Local\lazygit"                                = 'lazygit\.config\lazygit'
  "$HOME\AppData\Roaming\neovide"                              = 'neovide\.config\neovide'
  "$HOME\AppData\Roaming\yazi\config"                          = 'yazi\.config\yazi'
  "$HOME\.ideavimrc"                                           = 'idea\.ideavimrc'

  # 终端
  "$HOME\.config\wezterm"                                      = 'wezterm\.config\wezterm'
  "$HOME\AppData\Roaming\alacritty"                            = 'alacritty\.config\alacritty'
  "$HOME\AppData\Roaming\nushell"                              = 'nushell\.config\nushell'
  "$HOME\AppData\Roaming\Zellij"                               = 'zellij\.config\zellij'

  # 窗口管理器 / 状态栏
  "$HOME\.glzr"                                                = 'glzr'

  # "$HOME\AppData\Local\Packages\Microsoft.WindowsTerminal_8wekyb3d8bbwe\LocalState\settings.json" = 'windowsterminal\settings.json'
}

$failed = @()

# 预检：没有开发者模式/管理员权限时，文件级符号链接会失败。
# 先探测一次，失败则完全不动已有的文件链接，避免把能用的链接删掉。
$canSymlinkFile = $true
try {
  $probe = Join-Path $env:TEMP ("dotfiles-probe-" + [guid]::NewGuid().ToString('N'))
  New-Item -ItemType SymbolicLink -Path $probe -Target $repo -ErrorAction Stop | Out-Null
  Remove-Item -LiteralPath $probe -Force
}
catch {
  $canSymlinkFile = $false
}

foreach ($kv in $links.GetEnumerator()) {
  $dst = $kv.Key
  $src = Join-Path $repo $kv.Value

  if (-not (Test-Path -LiteralPath $src)) {
    Write-Warning "跳过（源不存在）：$src"
    $failed += $dst
    continue
  }

  $srcIsDir = (Get-Item -LiteralPath $src -Force).PSIsContainer

  if (-not $srcIsDir -and -not $canSymlinkFile) {
    Write-Warning "跳过（需要开发者模式才能创建文件链接）：$dst"
    $failed += $dst
    continue
  }

  if (Test-Path -LiteralPath $dst) {
    $item = Get-Item -LiteralPath $dst -Force
    if ($item.LinkType) {
      # 旧链接，直接重建
      Remove-Item -LiteralPath $dst -Force -ErrorAction Stop
    }
    else {
      # 真实文件/目录：备份，不删除
      $bak = "$dst.bak-$(Get-Date -Format 'yyyyMMdd-HHmmss')"
      Move-Item -LiteralPath $dst -Destination $bak -ErrorAction Stop
      Write-Host "已备份：$dst -> $bak"
    }
  }

  $parent = Split-Path -Parent $dst
  if (-not (Test-Path -LiteralPath $parent)) {
    New-Item -ItemType Directory -Path $parent -Force | Out-Null
  }

  try {
    if ($srcIsDir) {
      New-Item -ItemType Junction -Path $dst -Target $src | Out-Null
    }
    else {
      New-Item -ItemType SymbolicLink -Path $dst -Target $src | Out-Null
    }
    Write-Host "链接：$dst -> $src"
  }
  catch {
    Write-Warning "失败：$dst ($($_.Exception.Message))"
    $failed += $dst
  }
}

if ($failed.Count) {
  Write-Warning ("以下条目未能创建：`n" + ($failed -join "`n"))
  Write-Warning "文件类链接需要「开发者模式」或管理员权限：设置 → 系统 → 开发者选项 → 开发者模式"
}
else {
  Write-Host "全部完成。"
}
