#!/bin/bash
# 01-backup.sh
# 备份关键设置文件到 ./backups/<时间戳>/，只做复制，不修改任何原文件。
# 换机或重装前在旧机器上执行一次，把整个 backups 目录带走。

set -uo pipefail

TS="$(date +%Y%m%d-%H%M%S)"
BASE="$(cd "$(dirname "$0")" && pwd)/backups/$TS"
mkdir -p "$BASE/prefs" "$BASE/appsupport" "$BASE/launchagents" "$BASE/bin" "$BASE/shell"

echo "备份到 $BASE"

copy() {
  # copy <源> <目标目录>
  if [ -e "$1" ]; then
    cp -R "$1" "$2/" 2>/dev/null && echo "  ok   $1" || echo "  FAIL $1"
  else
    echo "  skip $1（不存在）"
  fi
}

echo "[1/5] 系统偏好 plist"
for d in \
  "$HOME/Library/Preferences/.GlobalPreferences.plist" \
  "$HOME/Library/Preferences/com.apple.symbolichotkeys.plist" \
  "$HOME/Library/Preferences/com.apple.dock.plist" \
  "$HOME/Library/Preferences/com.apple.finder.plist" \
  "$HOME/Library/Preferences/com.apple.screencapture.plist" \
  "$HOME/Library/Preferences/com.apple.HIToolbox.plist" \
  "$HOME/Library/Preferences/com.apple.AppleMultitouchTrackpad.plist" \
  "$HOME/Library/Preferences/com.apple.driver.AppleBluetoothMultitouch.trackpad.plist" \
  "$HOME/Library/Preferences/com.apple.driver.AppleBluetoothMultitouch.mouse.plist" \
  "$HOME/Library/Preferences/com.apple.universalaccess.plist" \
  "$HOME/Library/Preferences/com.apple.menuextra.clock.plist" \
  "$HOME/Library/Preferences/ByHost" ; do
  copy "$d" "$BASE/prefs"
done

echo "[2/5] 第三方工具 plist"
for d in \
  "$HOME/Library/Preferences/pro.betterdisplay.BetterDisplay.plist" \
  "$HOME/Library/Preferences/com.nuebling.mac-mouse-fix.plist" \
  "$HOME/Library/Preferences/com.nuebling.mac-mouse-fix.helper.plist" \
  "$HOME/Library/Preferences/com.Snipaste.plist" \
  "$HOME/Library/Preferences/org.yuanli.utools.plist" \
  "$HOME/Library/Preferences/org.pqrs.Karabiner-Elements.Settings.plist" \
  "$HOME/Library/Preferences/com.googlecode.iterm2.plist" ; do
  copy "$d" "$BASE/prefs"
done

echo "[3/5] 应用配置目录"
copy "$HOME/.config/karabiner" "$BASE/appsupport"
copy "$HOME/Library/Application Support/com.nuebling.mac-mouse-fix/config.plist" "$BASE/appsupport"
# Snipaste 的真实设置不在 ~/Library/Preferences 的 plist 里，而在 ~/.snipaste/config.ini
# 只备份 config.ini。同目录下的 history/ 是截图历史（图片内容 + 数十 MB），故意不备份
mkdir -p "$BASE/appsupport/snipaste"
copy "$HOME/.snipaste/config.ini" "$BASE/appsupport/snipaste"

echo "[4/5] 开机项与自建脚本"
copy "$HOME/Library/LaunchAgents" "$BASE/launchagents"
copy "$HOME/bin/displayplacer" "$BASE/bin"
# ~/bin 下若还有其他自建脚本，在这里逐条加，例如：
# copy "$HOME/bin/your-script.sh" "$BASE/bin"

echo "[5/5] Shell 配置与软件清单"
# 四个 shell 配置位置都要备份，只拿 .zshrc 会漏掉 PATH 设置
copy "$HOME/.zshrc" "$BASE/shell"
copy "$HOME/.zprofile" "$BASE/shell"
copy "$HOME/.zshenv" "$BASE/shell"
copy "$HOME/.profile" "$BASE/shell"
# git 全局配置与全局 hooks（core.hooksPath 指向的目录对所有仓库生效）
copy "$HOME/.gitconfig" "$BASE/shell"
copy "$HOME/.git-hooks" "$BASE/shell"
# 命令行工具的点配置
copy "$HOME/.config/htop" "$BASE/shell"
copy "$HOME/.vim" "$BASE/shell"
# 自装字体：默认只导出文件名清单，不复制字体本体。
# 原因：用户字体目录里常有企业内部授权字体或商业授权字体，不应随备份目录外流
#（备份目录可能被提交到仓库、同步到网盘或转交他人）。
# 确实需要连字体一起迁移时显式开启：BACKUP_FONTS=1 ./01-backup.sh
if [ -d "$HOME/Library/Fonts" ]; then
  ls -1 "$HOME/Library/Fonts" > "$BASE/fonts-list.txt" 2>/dev/null
  echo "  ok   ~/Library/Fonts 清单 -> fonts-list.txt"
  if [ "${BACKUP_FONTS:-0}" = "1" ]; then
    mkdir -p "$BASE/fonts"
    cp -R "$HOME/Library/Fonts/." "$BASE/fonts/" 2>/dev/null \
      && echo "  ok   ~/Library/Fonts 字体本体（BACKUP_FONTS=1 已开启）" \
      || echo "  FAIL ~/Library/Fonts 字体本体"
  else
    echo "  skip 字体本体（默认不复制。如需迁移字体：BACKUP_FONTS=1 ./01-backup.sh）"
  fi
fi
# 不在 defaults 体系里的设置，导出成文本留档（恢复时手工对照，没有可靠的批量写回方式）
pmset -g custom > "$BASE/pmset-custom.txt" 2>&1 || true
systemextensionsctl list > "$BASE/system-extensions.txt" 2>&1 || true
lpstat -p > "$BASE/printers.txt" 2>&1 || true
copy "$HOME/Library/Preferences/com.apple.LaunchServices/com.apple.launchservices.secure.plist" "$BASE/prefs"
/opt/homebrew/bin/brew leaves > "$BASE/brew-leaves.txt" 2>/dev/null || true
/opt/homebrew/bin/brew list --formula > "$BASE/brew-formula.txt" 2>/dev/null || true
/opt/homebrew/bin/brew list --cask > "$BASE/brew-cask.txt" 2>/dev/null || true
ls -1 "$HOME/.vscode/extensions" 2>/dev/null | grep -v extensions.json > "$BASE/vscode-extensions.txt" || true
ls -1 /Applications > "$BASE/applications.txt" 2>/dev/null || true

echo
echo "备份完成：$BASE"
du -sh "$BASE" 2>/dev/null
