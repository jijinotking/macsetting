#!/bin/bash
# 03-apply-system-prefs.sh
# 恢复系统偏好：键盘、鼠标、触控板、快捷键、Dock、触发角、菜单栏时钟、文本替换。
# 所有数值来自 2026-09-18 从本机采集到的实际配置，只写入当时被显式设置过的项，
# 采集时为「系统默认」的项一律不写，避免把默认值固化成硬编码。
#
# 用法：
#   ./03-apply-system-prefs.sh              执行写入
#   ./03-apply-system-prefs.sh --dry-run    只打印将要执行的命令
#
# 执行后需要注销并重新登录，部分项（快捷键、触控板）才会完全生效。

set -uo pipefail

DRY=0
[ "${1:-}" = "--dry-run" ] && DRY=1

run() {
  if [ $DRY -eq 1 ]; then
    printf '  '; printf '%q ' "$@"; echo
  else
    "$@"
  fi
}

echo "[1/8] 外观与全局界面"
run defaults write -g AppleInterfaceStyle -string Dark
run defaults write -g AppleMiniaturizeOnDoubleClick -bool false
run defaults write -g NSTableViewDefaultSizeMode -int 3
run defaults write -g AppleAntiAliasingThreshold -int 4
run defaults write -g com.apple.sound.beep.flash -int 0
run defaults write -g com.apple.springing.enabled -bool true
run defaults write -g com.apple.springing.delay -float 0.5

echo "[2/8] 键盘与文本输入"
run defaults write -g AppleKeyboardUIMode -int 0
run defaults write -g NSAutomaticCapitalizationEnabled -bool true
run defaults write -g NSAutomaticPeriodSubstitutionEnabled -bool true
run defaults write -g KB_DoubleQuoteOption -string '“abc”'
run defaults write -g KB_SingleQuoteOption -string '‘abc’'
# 文本替换：改成你自己的缩写与展开内容，可写多条，用逗号分隔多个字典
run defaults write -g NSUserDictionaryReplacementItems -array '{ on = 1; replace = "omw"; with = "on my way"; }'

echo "[3/8] 鼠标与触控板（currentHost 层）"
run defaults -currentHost write -g com.apple.mouse.tapBehavior -int 1
run defaults -currentHost write -g com.apple.trackpad.enableSecondaryClick -bool true
run defaults -currentHost write -g com.apple.trackpad.momentumScroll -bool true
run defaults -currentHost write -g com.apple.trackpad.pinchGesture -bool true
run defaults -currentHost write -g com.apple.trackpad.rotateGesture -bool true
run defaults -currentHost write -g com.apple.trackpad.scrollBehavior -int 2
run defaults -currentHost write -g com.apple.trackpad.threeFingerDragGesture -int 0
run defaults -currentHost write -g com.apple.trackpad.threeFingerTapGesture -int 0
run defaults -currentHost write -g com.apple.trackpad.threeFingerHorizSwipeGesture -int 2
run defaults -currentHost write -g com.apple.trackpad.threeFingerVertSwipeGesture -int 2
run defaults -currentHost write -g com.apple.trackpad.fourFingerHorizSwipeGesture -int 2
run defaults -currentHost write -g com.apple.trackpad.fourFingerVertSwipeGesture -int 2
run defaults -currentHost write -g com.apple.trackpad.fourFingerPinchSwipeGesture -int 2
run defaults -currentHost write -g com.apple.trackpad.fiveFingerPinchSwipeGesture -int 2
run defaults -currentHost write -g com.apple.trackpad.twoFingerDoubleTapGesture -int 1
run defaults -currentHost write -g com.apple.trackpad.twoFingerFromRightEdgeSwipeGesture -int 3
run defaults write -g com.apple.trackpad.forceClick -int 1

echo "[4/8] 内建触控板驱动层"
for DOMAIN in com.apple.AppleMultitouchTrackpad com.apple.driver.AppleBluetoothMultitouch.trackpad; do
  run defaults write $DOMAIN Clicking -bool true
  run defaults write $DOMAIN Dragging -bool false
  run defaults write $DOMAIN DragLock -bool false
  run defaults write $DOMAIN TrackpadRightClick -bool true
  run defaults write $DOMAIN TrackpadCornerSecondaryClick -int 0
  run defaults write $DOMAIN TrackpadHandResting -bool true
  run defaults write $DOMAIN TrackpadHorizScroll -int 1
  run defaults write $DOMAIN TrackpadMomentumScroll -bool true
  run defaults write $DOMAIN TrackpadPinch -bool true
  run defaults write $DOMAIN TrackpadRotate -bool true
  run defaults write $DOMAIN TrackpadScroll -bool true
  run defaults write $DOMAIN TrackpadThreeFingerDrag -bool false
  run defaults write $DOMAIN TrackpadThreeFingerTapGesture -int 0
  run defaults write $DOMAIN TrackpadTwoFingerDoubleTapGesture -int 1
  run defaults write $DOMAIN TrackpadTwoFingerFromRightEdgeSwipeGesture -int 3
  run defaults write $DOMAIN TrackpadThreeFingerHorizSwipeGesture -int 2
  run defaults write $DOMAIN TrackpadThreeFingerVertSwipeGesture -int 2
  run defaults write $DOMAIN TrackpadFourFingerHorizSwipeGesture -int 2
  run defaults write $DOMAIN TrackpadFourFingerVertSwipeGesture -int 2
  run defaults write $DOMAIN TrackpadFourFingerPinchGesture -int 2
  run defaults write $DOMAIN TrackpadFiveFingerPinchGesture -int 2
  run defaults write $DOMAIN USBMouseStopsTrackpad -int 0
done
# 内建触控板独有：点按力度与触感反馈
run defaults write com.apple.AppleMultitouchTrackpad FirstClickThreshold -int 1
run defaults write com.apple.AppleMultitouchTrackpad SecondClickThreshold -int 1
run defaults write com.apple.AppleMultitouchTrackpad ActuateDetents -int 1
run defaults write com.apple.AppleMultitouchTrackpad ForceSuppressed -bool false

echo "[5/8] 系统快捷键"
# 60 = 上一个输入源 Control+Space
run defaults write com.apple.symbolichotkeys AppleSymbolicHotKeys -dict-add 60 \
  '{ enabled = 1; value = { parameters = (32, 49, 262144); type = standard; }; }'
# 61 = 输入法菜单中下一个输入源 Control+Option+Space
run defaults write com.apple.symbolichotkeys AppleSymbolicHotKeys -dict-add 61 \
  '{ enabled = 1; value = { parameters = (32, 49, 786432); type = standard; }; }'
# 64 = Spotlight Command+Space
run defaults write com.apple.symbolichotkeys AppleSymbolicHotKeys -dict-add 64 \
  '{ enabled = 1; value = { parameters = (65535, 49, 1048576); type = standard; }; }'
# 65 = 访达搜索窗口 Command+Option+Space
run defaults write com.apple.symbolichotkeys AppleSymbolicHotKeys -dict-add 65 \
  '{ enabled = 1; value = { parameters = (65535, 49, 1572864); type = standard; }; }'
# 79-82 = 空间切换，保持启用且使用默认组合键
for ID in 79 80 81 82; do
  run defaults write com.apple.symbolichotkeys AppleSymbolicHotKeys -dict-add $ID '{ enabled = 1; }'
done
# 15-26 = 辅助功能一组（缩放、反转颜色、对比度、VoiceOver 等）成组关闭
for ID in 15 16 17 18 19 20 21 22 23 24 25 26; do
  run defaults write com.apple.symbolichotkeys AppleSymbolicHotKeys -dict-add $ID '{ enabled = 0; }'
done
# 164 = 快速备忘录一类功能键，关闭并清空参数
run defaults write com.apple.symbolichotkeys AppleSymbolicHotKeys -dict-add 164 \
  '{ enabled = 0; value = { parameters = (65535, 65535, 0); type = standard; }; }'

echo "[6/8] Dock 与触发角"
run defaults write com.apple.dock tilesize -int 19
run defaults write com.apple.dock wvous-br-corner -int 14
run defaults write com.apple.dock wvous-br-modifier -int 0

echo "[7/8] 菜单栏时钟"
run defaults write com.apple.menuextra.clock ShowAMPM -bool true
run defaults write com.apple.menuextra.clock ShowDate -int 0
run defaults write com.apple.menuextra.clock ShowDayOfWeek -bool true

echo "[8/8] 访达"
run defaults write com.apple.finder FK_AppCentricShowSidebar -bool true

if [ $DRY -eq 1 ]; then
  echo
  echo "以上为 dry-run，未做任何修改。去掉 --dry-run 后才会写入。"
  exit 0
fi

echo
echo "重启相关进程"
killall Dock 2>/dev/null
killall Finder 2>/dev/null
killall SystemUIServer 2>/dev/null

cat <<'NOTE'

写入完成。以下几点必须手工处理，脚本无法覆盖：

1. 系统字体尺寸（本机为 XL/XXL）在「系统设置 → 辅助功能 → 显示」里调整，
   写 defaults 不可靠，容易与 UI 状态不一致。
2. 输入法（ABC + 简体拼音）需在「键盘 → 文字输入 → 输入法」里添加，
   直接写 HIToolbox 的输入源数组有可能被系统覆盖回默认。
3. 隐私权限（辅助功能、输入监控、屏幕录制）无法脚本化，
   Mac Mouse Fix、Karabiner、Snipaste、uTools、BetterDisplay 都依赖它。
4. 快捷键改动需注销重新登录后完全生效。
NOTE
