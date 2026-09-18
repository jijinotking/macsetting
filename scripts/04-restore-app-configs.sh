#!/bin/bash
# 04-restore-app-configs.sh
# 从 01-backup.sh 产出的备份目录恢复第三方工具配置。
#
# 用法：
#   ./04-restore-app-configs.sh                       使用 backups 下最新的一份备份
#   ./04-restore-app-configs.sh backups/20260918-1530  指定备份目录
#
# 恢复前会先把现有配置改名为 .bak-<时间戳> 保留，不直接销毁。

set -uo pipefail

HERE="$(cd "$(dirname "$0")" && pwd)"
TS="$(date +%Y%m%d-%H%M%S)"

if [ -n "${1:-}" ]; then
  SRC="$1"
else
  SRC="$(ls -1dt "$HERE"/backups/*/ 2>/dev/null | head -1)"
fi

if [ -z "${SRC:-}" ] || [ ! -d "$SRC" ]; then
  echo "错误：找不到备份目录。请先运行 01-backup.sh，或手动指定路径。"
  exit 1
fi

SRC="${SRC%/}"
echo "从 $SRC 恢复"

# 恢复前先关掉正在读写这些配置的应用，否则退出时会把旧值写回
echo "[1/4] 退出相关应用"
for APP in "Mac Mouse Fix" "Karabiner-Elements" "BetterDisplay" "Snipaste" "iTerm2"; do
  osascript -e "tell application \"$APP\" to quit" 2>/dev/null && echo "  已退出 $APP"
done
sleep 2
killall "Mac Mouse Fix Helper" 2>/dev/null

restore_file() {
  # restore_file <备份内文件> <目标路径>
  local from="$1" to="$2"
  if [ ! -e "$from" ]; then
    echo "  skip $(basename "$to")（备份中不存在）"
    return
  fi
  mkdir -p "$(dirname "$to")"
  if [ -e "$to" ]; then
    mv "$to" "$to.bak-$TS" 2>/dev/null
  fi
  cp -R "$from" "$to" && echo "  ok   $to" || echo "  FAIL $to"
}

echo "[2/4] Karabiner-Elements"
restore_file "$SRC/appsupport/karabiner/karabiner.json" "$HOME/.config/karabiner/karabiner.json"
restore_file "$SRC/prefs/org.pqrs.Karabiner-Elements.Settings.plist" \
             "$HOME/Library/Preferences/org.pqrs.Karabiner-Elements.Settings.plist"

echo "[3/4] Mac Mouse Fix / BetterDisplay / Snipaste / uTools / iTerm2"
restore_file "$SRC/appsupport/config.plist" \
             "$HOME/Library/Application Support/com.nuebling.mac-mouse-fix/config.plist"
restore_file "$SRC/prefs/com.nuebling.mac-mouse-fix.plist" \
             "$HOME/Library/Preferences/com.nuebling.mac-mouse-fix.plist"
restore_file "$SRC/prefs/pro.betterdisplay.BetterDisplay.plist" \
             "$HOME/Library/Preferences/pro.betterdisplay.BetterDisplay.plist"
restore_file "$SRC/prefs/com.Snipaste.plist" \
             "$HOME/Library/Preferences/com.Snipaste.plist"
# Snipaste 的快捷键、开机自启、上次保存目录都在这个 ini 里，plist 只有窗口状态
restore_file "$SRC/appsupport/snipaste/config.ini" "$HOME/.snipaste/config.ini"
restore_file "$SRC/prefs/org.yuanli.utools.plist" \
             "$HOME/Library/Preferences/org.yuanli.utools.plist"
restore_file "$SRC/prefs/com.googlecode.iterm2.plist" \
             "$HOME/Library/Preferences/com.googlecode.iterm2.plist"

echo "[4/4] 自建脚本与开机项"
restore_file "$SRC/bin/displayplacer" "$HOME/bin/displayplacer"
[ -f "$HOME/bin/displayplacer" ] && chmod +x "$HOME/bin/displayplacer"

echo
echo "偏好缓存刷新（macOS 会缓存 plist，必须让 cfprefsd 重读）"
killall cfprefsd 2>/dev/null
sleep 1

cat <<'NOTE'

恢复完成。原有配置已改名为 <文件>.bak-<时间戳> 保留在原处。

接下来必须手工完成：

1. 逐个启动 Karabiner-Elements、Mac Mouse Fix、BetterDisplay、Snipaste、uTools，
   按提示在「系统设置 → 隐私与安全性」中授予辅助功能 / 输入监控 / 屏幕录制权限。
2. Karabiner 首次运行需在「隐私与安全性 → 通用」批准 DriverKit 系统扩展，
   批准后需重启，虚拟键盘 Karabiner DriverKit VirtualHIDKeyboard 才会出现。
3. BetterDisplay 需要重新输入授权码，之后确认外接屏的 HiDPI 覆盖已生效
   （显示器名字会带上 HiDPI 后缀），再运行 02-apply-display.sh。
4. 开机项 plist 不自动 load，确认内容后手动执行：
   launchctl load ~/Library/LaunchAgents/<label>.plist
NOTE
