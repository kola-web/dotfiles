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

  # Windows Terminal（Store 版）。WT 保存设置时会重写该文件，可能顶掉符号链接，
  # 用 Profile 里的 wt-sync 把改动收回仓库并重建链接。
  "$HOME\AppData\Local\Packages\Microsoft.WindowsTerminal_8wekyb3d8bbwe\LocalState\settings.json" = 'windowsterminal\settings.json'
  # 非 Store 版路径不同，需要时取消注释：
  # "$HOME\AppData\Local\Microsoft\Windows Terminal\settings.json" = 'windowsterminal\settings.json'
}

$failed = @()

# 创建链接的真实判定：某些环境下 New-Item/mklink 会抛出「参数错误」，
# 但链接其实已经建成。因此一律以「创建后是否存在且是链接」为准。
function New-LinkQuietly {
  param([string]$Path, [string]$Target, [bool]$IsDir)

  # 结果以「是否真的建成链接」为准：部分环境下 cmdlet 会返回错误但链接已创建
  try {
    if ($IsDir) {
      New-Item -ItemType Junction -Path $Path -Target $Target -ErrorAction Stop | Out-Null
    }
    else {
      New-Item -ItemType SymbolicLink -Path $Path -Target $Target -ErrorAction Stop | Out-Null
    }
  }
  catch {
    # 忽略：下面统一校验结果
  }

  if (-not (Test-Path -LiteralPath $Path)) { return $false }
  return [bool](Get-Item -LiteralPath $Path -Force).LinkType
}

# 预检：先确认能否创建链接，避免把能用的旧链接删掉再建失败
$probeDir = Join-Path $env:TEMP ("dotfiles-probe-" + [guid]::NewGuid().ToString('N'))
$canSymlink = New-LinkQuietly -Path $probeDir -Target $repo -IsDir $true
if (Test-Path -LiteralPath $probeDir) { Remove-Item -LiteralPath $probeDir -Force -ErrorAction SilentlyContinue }

foreach ($kv in $links.GetEnumerator()) {
  $dst = $kv.Key
  $src = Join-Path $repo $kv.Value

  if (-not (Test-Path -LiteralPath $src)) {
    Write-Warning "跳过（源不存在）：$src"
    $failed += $dst
    continue
  }

  $srcIsDir = (Get-Item -LiteralPath $src -Force).PSIsContainer

  if (-not $canSymlink) {
    Write-Warning "跳过（当前无法创建链接）：$dst"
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

  if (New-LinkQuietly -Path $dst -Target $src -IsDir $srcIsDir) {
    Write-Host "链接：$dst -> $src"
  }
  else {
    Write-Warning "失败：$dst"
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
