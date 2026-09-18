#!/bin/bash
# 00-collect.sh
# 重新采集当前 Mac 的设置快照，只读，不修改任何配置。
# 输出目录：./snapshots/<时间戳>/

set -uo pipefail

TS="$(date +%Y%m%d-%H%M%S)"
OUT="$(cd "$(dirname "$0")" && pwd)/snapshots/$TS"
mkdir -p "$OUT"

echo "采集中，输出到 $OUT"

# 系统与硬件
{
  sw_vers
  echo
  system_profiler SPHardwareDataType 2>/dev/null
  echo "ComputerName: $(scutil --get ComputerName 2>/dev/null)"
} > "$OUT/system.txt" 2>&1

# 显示器
{
  system_profiler SPDisplaysDataType 2>/dev/null
  echo "=== displayplacer list ==="
  if [ -x "$HOME/bin/displayplacer" ]; then
    "$HOME/bin/displayplacer" list 2>/dev/null
  else
    echo "displayplacer 未安装于 ~/bin/displayplacer"
  fi
} > "$OUT/displays.txt" 2>&1

# 全局偏好
defaults read -g               > "$OUT/globalprefs.txt"          2>&1
defaults -currentHost read -g  > "$OUT/globalprefs-currenthost.txt" 2>&1

# 输入设备
{
  echo "=== AppleMultitouchTrackpad ==="
  defaults read com.apple.AppleMultitouchTrackpad 2>/dev/null
  echo "=== Bluetooth Trackpad ==="
  defaults read com.apple.driver.AppleBluetoothMultitouch.trackpad 2>/dev/null
  echo "=== Bluetooth Mouse ==="
  defaults read com.apple.driver.AppleBluetoothMultitouch.mouse 2>/dev/null
  echo "=== HID 设备 ==="
  ioreg -c IOHIDDevice -r -d 1 2>/dev/null | grep -E '"Product"' | sort -u
} > "$OUT/input-devices.txt" 2>&1

# 快捷键与输入法
{
  echo "=== AppleSymbolicHotKeys ==="
  defaults read com.apple.symbolichotkeys AppleSymbolicHotKeys 2>/dev/null
  echo "=== 输入源 ==="
  defaults read com.apple.HIToolbox AppleEnabledInputSources 2>/dev/null
  echo "=== 当前输入源 ==="
  defaults read com.apple.HIToolbox AppleSelectedInputSources 2>/dev/null
} > "$OUT/hotkeys.txt" 2>&1

# 桌面与截屏
{
  echo "=== Dock ==="
  defaults read com.apple.dock 2>/dev/null
  echo "=== screencapture ==="
  defaults read com.apple.screencapture 2>/dev/null
  echo "=== Finder ==="
  defaults read com.apple.finder 2>/dev/null
} > "$OUT/desktop.txt" 2>&1

# 第三方工具配置
{
  echo "=== BetterDisplay ==="
  defaults read pro.betterdisplay.BetterDisplay 2>/dev/null
  echo "=== Mac Mouse Fix ==="
  plutil -p "$HOME/Library/Application Support/com.nuebling.mac-mouse-fix/config.plist" 2>/dev/null
  echo "=== Karabiner ==="
  cat "$HOME/.config/karabiner/karabiner.json" 2>/dev/null
  echo "=== Snipaste plist（只有窗口状态）==="
  defaults read com.Snipaste 2>/dev/null
  echo "=== Snipaste config.ini（快捷键等真实设置）==="
  cat "$HOME/.snipaste/config.ini" 2>/dev/null
} > "$OUT/apps-config.txt" 2>&1

# 软件与扩展清单
{
  echo "=== /Applications ==="
  ls -1 /Applications 2>/dev/null
  echo "=== ~/Applications ==="
  ls -1 "$HOME/Applications" 2>/dev/null
  echo "=== brew formulae ==="
  /opt/homebrew/bin/brew list --formula 2>/dev/null
  echo "=== brew casks ==="
  /opt/homebrew/bin/brew list --cask 2>/dev/null
  echo "=== VS Code 扩展 ==="
  ls -1 "$HOME/.vscode/extensions" 2>/dev/null | grep -v extensions.json
} > "$OUT/software.txt" 2>&1

# 开机项
{
  echo "=== ~/Library/LaunchAgents ==="
  ls -1 "$HOME/Library/LaunchAgents" 2>/dev/null
  echo "=== /Library/LaunchAgents ==="
  ls -1 /Library/LaunchAgents 2>/dev/null
  echo "=== /Library/LaunchDaemons ==="
  ls -1 /Library/LaunchDaemons 2>/dev/null
} > "$OUT/startup.txt" 2>&1

echo "完成。文件列表："
ls -1 "$OUT"
