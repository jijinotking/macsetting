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
  echo "=== 已激活的系统扩展（含 DriverKit 与网络扩展）==="
  systemextensionsctl list 2>/dev/null
} > "$OUT/startup.txt" 2>&1

# 易漏项：不在 defaults 体系里、或不在 ~/Library 下的配置
{
  echo "=== 家目录根层的点目录与点文件 ==="
  echo "（配置与数据混在一起，备份时只取配置，跳过 .cache/.npm/.ollama 这类数据与缓存）"
  ls -1d "$HOME"/.[a-zA-Z]* 2>/dev/null | while read -r p; do
    printf "%-8s %s\n" "$(du -sh "$p" 2>/dev/null | cut -f1)" "$(basename "$p")"
  done | sort -k2
  echo
  echo "=== ~/.config 下的工具配置 ==="
  ls -1 "$HOME/.config" 2>/dev/null
  echo
  echo "=== Shell 配置文件（四个位置都要查，不止 .zshrc）==="
  for f in "$HOME/.zshenv" "$HOME/.zprofile" "$HOME/.zshrc" "$HOME/.profile" "$HOME/.zlogin"; do
    [ -f "$f" ] && echo "--- $f ---" && cat "$f"
  done
  echo
  echo "=== git 全局配置 ==="
  cat "$HOME/.gitconfig" 2>/dev/null
  echo "--- 全局 hooks（core.hooksPath 指向的目录）---"
  ls -1 "$HOME/.git-hooks" 2>/dev/null
  echo
  echo "=== 自装字体 ==="
  ls -1 "$HOME/Library/Fonts" 2>/dev/null
  echo
  echo "=== 电源与睡眠（不在 defaults 里，只能用 pmset 读）==="
  pmset -g custom 2>/dev/null
  echo
  echo "=== 打印机 ==="
  lpstat -p 2>/dev/null
  echo
  echo "=== 默认应用关联条目数（LaunchServices）==="
  plutil -p "$HOME/Library/Preferences/com.apple.LaunchServices/com.apple.launchservices.secure.plist" 2>/dev/null \
    | grep -cE "LSHandlerContentType|LSHandlerURLScheme"
} > "$OUT/easy-to-miss.txt" 2>&1

echo "完成。文件列表："
ls -1 "$OUT"
