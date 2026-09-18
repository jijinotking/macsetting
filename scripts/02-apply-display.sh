#!/bin/bash
# 02-apply-display.sh
# 用 displayplacer 恢复多屏布局。屏幕标识与参数从 display.conf 读取，
# 该文件不入版本库，需从 display.conf.example 复制后填入本机实际值。
#
# 前置条件：
#   1. ~/bin/displayplacer 存在且可执行
#   2. 若某块屏依赖 BetterDisplay 一类工具注入 HiDPI 模式，该工具必须已运行并已授权，
#      否则目标分辨率在系统里不存在，写入必然失败
#
# 用法：
#   ./02-apply-display.sh            应用 display.conf 中的布局
#   ./02-apply-display.sh --list     打印当前布局与全部可用模式，不做修改
#   ./02-apply-display.sh --install  把本脚本注册为登录时自动执行

set -uo pipefail

DP="$HOME/bin/displayplacer"
HERE="$(cd "$(dirname "$0")" && pwd)"
CONF="$(dirname "$HERE")/display.conf"
LOG="$HOME/bin/display_settings.log"
AGENT_LABEL="com.user.display-layout"
AGENT_PLIST="$HOME/Library/LaunchAgents/$AGENT_LABEL.plist"

if [ ! -x "$DP" ]; then
  cat <<'MSG'
错误：未找到 ~/bin/displayplacer

displayplacer 不通过 Homebrew 分发，需要手动获取：
  https://github.com/jakehilborn/displayplacer/releases
下载后放到 ~/bin/displayplacer 并 chmod +x。
MSG
  exit 1
fi

if [ "${1:-}" = "--list" ]; then
  "$DP" list
  exit 0
fi

if [ "${1:-}" = "--install" ]; then
  cat > "$AGENT_PLIST" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>Label</key>
    <string>$AGENT_LABEL</string>
    <key>ProgramArguments</key>
    <array>
        <string>$HERE/$(basename "$0")</string>
    </array>
    <key>RunAtLoad</key>
    <true/>
    <key>StandardOutPath</key>
    <string>$HOME/bin/display_settings_stdout.log</string>
    <key>StandardErrorPath</key>
    <string>$HOME/bin/display_settings_stderr.log</string>
</dict>
</plist>
PLIST
  launchctl unload "$AGENT_PLIST" 2>/dev/null
  launchctl load "$AGENT_PLIST" 2>/dev/null
  echo "已注册登录项 $AGENT_LABEL，指向 $HERE/$(basename "$0")"
  exit 0
fi

if [ ! -f "$CONF" ]; then
  echo "错误：未找到 $CONF"
  echo "先执行： cp display.conf.example display.conf"
  echo "再用 ./scripts/02-apply-display.sh --list 取到屏幕标识填进去。"
  exit 1
fi

# shellcheck disable=SC1090
. "$CONF"

if [ -z "${DISPLAY_1:-}" ]; then
  echo "错误：display.conf 里至少要定义 DISPLAY_1"
  exit 1
fi

if printf '%s' "${DISPLAY_1}${DISPLAY_2:-}" | grep -q '<'; then
  echo "错误：display.conf 里还留着 <...> 占位符，请先填入真实的屏幕标识。"
  echo "运行 ./scripts/02-apply-display.sh --list 查看 Persistent screen id。"
  exit 1
fi

# 组装参数：只把非空的 DISPLAY_N 传给 displayplacer，支持任意屏数
ARGS=()
for VAR in DISPLAY_1 DISPLAY_2 DISPLAY_3 DISPLAY_4; do
  eval "VAL=\${$VAR:-}"
  [ -n "$VAL" ] && ARGS+=("$VAL")
done

FALLBACK_ARGS=()
for VAR in DISPLAY_1_FALLBACK DISPLAY_2_FALLBACK DISPLAY_3_FALLBACK DISPLAY_4_FALLBACK; do
  eval "VAL=\${$VAR:-}"
  if [ -n "$VAL" ] && ! printf '%s' "$VAL" | grep -q '<'; then
    FALLBACK_ARGS+=("$VAL")
  fi
done

# 登录场景下必须等显示器就绪
if [ "${SKIP_WAIT:-0}" != "1" ]; then
  sleep "${WAIT_SECONDS:-5}"
fi

"$DP" "${ARGS[@]}"
RC=$?

if [ $RC -ne 0 ] && [ ${#FALLBACK_ARGS[@]} -gt 0 ]; then
  echo "按主标识应用失败（返回码 $RC），改用备用标识重试" | tee -a "$LOG"
  "$DP" "${FALLBACK_ARGS[@]}"
  RC=$?
fi

if [ $RC -eq 0 ]; then
  echo "$(date): display layout applied" >> "$LOG"
  echo "布局已应用。"
else
  echo "$(date): display layout FAILED rc=$RC" >> "$LOG"
  cat <<'MSG'
应用失败。常见原因，按可能性排序：
  1. 目标分辨率不存在。若该模式由 BetterDisplay 注入，确认它已启动并已获得权限。
  2. 外接屏未连接，或连接后系统还没枚举完。
  3. 屏幕 UUID 已变化（换机、换主板、换线序都可能导致），
     重新运行 --list 取新值更新 display.conf。
MSG
  exit $RC
fi
