#!/bin/bash
# 05-reinstall-toolchain.sh
# 重装命令行工具链与编辑器扩展，并列出需要手动安装的图形应用。
#
# 用法：
#   ./05-reinstall-toolchain.sh              执行安装
#   ./05-reinstall-toolchain.sh --list-only  只打印清单，不安装
#
# FORMULAE 与 VSCODE_EXTENSIONS 两个数组请按自己的实际清单修改。
# 取当前机器的清单：
#   brew leaves                 只列出手动安装的包，不含依赖，比 brew list 更适合迁移
#   ls ~/.vscode/extensions

set -uo pipefail

LIST_ONLY=0
[ "${1:-}" = "--list-only" ] && LIST_ONLY=1

BREW=/opt/homebrew/bin/brew

# 功能性 Homebrew 包，依赖库交给 brew 自行解析
FORMULAE=(
  htop
  vim
  pandoc
  node
  pv
  p7zip
  unar
  squashfs
  osx-cpu-temp
  cliclick
  tesseract
  tesseract-lang
  sqlite
  openssl@3
  libsodium
)

VSCODE_EXTENSIONS=(
  ms-python.python
  ms-python.vscode-pylance
  ms-python.debugpy
  ms-python.vscode-python-envs
  hediet.vscode-drawio
  purocean.drawio-preview
)

cat <<'MANUAL'
================ 需要手动安装的图形应用 ================

设置相关，优先装，后续配置恢复依赖它们
  BetterDisplay          为不支持 HiDPI 的外接屏注入 HiDPI 模式，付费，需授权码
                         https://github.com/waydabber/BetterDisplay
  Mac Mouse Fix          第三方鼠标指针与滚动优化
                         https://macmousefix.com
  Karabiner-Elements     键位改写，含 EventViewer，需批准 DriverKit 系统扩展
                         https://karabiner-elements.pqrs.org
  Snipaste               截图与贴图
                         https://zh.snipaste.com
  uTools                 启动器与工具箱
                         https://u.tools
  displayplacer          命令行多屏布局，非 brew 分发，下载后放到 ~/bin 并 chmod +x
                         https://github.com/jakehilborn/displayplacer/releases
  iTerm2                 终端，全局热键窗口
                         https://iterm2.com

其余应用请按自己的实际清单补充。取当前机器的清单：
  ls -1 /Applications
  ls -1 ~/Applications

注意 brew list --cask 若为空，说明全部图形应用都是手动安装或来自 App Store，
无法用一条 brew 命令批量恢复，这份手工清单就是唯一依据。

企业管控、安全合规类客户端按所在组织的 IT 指引安装，不要自行卸载或禁用其守护进程。

=======================================================
MANUAL

if [ $LIST_ONLY -eq 1 ]; then
  echo
  echo "Homebrew 包清单：${FORMULAE[*]}"
  echo "VS Code 扩展清单：${VSCODE_EXTENSIONS[*]}"
  exit 0
fi

echo
echo "[1/3] Homebrew"
if [ ! -x "$BREW" ]; then
  echo "未检测到 Homebrew，先执行官方安装命令后重跑本脚本："
  echo '  /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"'
  exit 1
fi
"$BREW" update
for f in "${FORMULAE[@]}"; do
  if "$BREW" list --formula "$f" >/dev/null 2>&1; then
    echo "  已存在 $f"
  else
    echo "  安装 $f"
    "$BREW" install "$f" || echo "  FAIL $f"
  fi
done

echo
echo "[2/3] VS Code 扩展"
CODE="$(command -v code || true)"
if [ -z "$CODE" ] && [ -x "/Applications/Visual Studio Code.app/Contents/Resources/app/bin/code" ]; then
  CODE="/Applications/Visual Studio Code.app/Contents/Resources/app/bin/code"
fi
if [ -z "$CODE" ]; then
  echo "  未找到 code 命令，先在 VS Code 里执行 Shell Command: Install 'code' command in PATH"
else
  for e in "${VSCODE_EXTENSIONS[@]}"; do
    "$CODE" --install-extension "$e" --force || echo "  FAIL $e"
  done
fi

echo
echo "[3/3] Shell 环境提示"
cat <<'NOTE'
  ~/.zshrc 与 ~/.zprofile 里的自定义内容需要手工带过去，典型的有：
    - 自定义函数与别名
    - tab 补全设置（如大小写不敏感的 zstyle matcher-list）
    - 版本管理器加载（nvm / pyenv / rbenv 等）
    - 各工具链写入的 PATH
  迁移时顺手检查有没有被不同安装器重复写入的同一条 PATH，去重不影响功能。
  已不再使用的包管理器 PATH（如 MacPorts）也可以一并删掉。
NOTE

echo
echo "完成。接下来运行 04-restore-app-configs.sh 恢复各应用配置。"
