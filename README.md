# macOS 设置盘点与迁移

一套用于盘点、备份、恢复 macOS 个性化设置的文档模板与脚本。覆盖显示器布局与 HiDPI 注入、鼠标与触控板、键盘改键与系统快捷键、输入法、Dock 与触发角、截图工具、开机项与 Shell 环境。

采集环境：MacBook Pro（Apple Silicon，M 系列），macOS 27.0，双屏（内建 Liquid Retina XDR + 27 寸 QHD 外接）。文档中的具体数值为该环境下的实测值，可作为参考格式；脚本已把机器相关标识抽成变量，换机时替换即可。

## 这套东西解决什么问题

macOS 的个性化设置散落在四个互不相通的地方：`defaults` 的普通域、`defaults -currentHost` 的按主机域、第三方工具自己的配置文件、以及只能在图形界面点选的隐私权限。重装或换机时，凭记忆逐项重设会漏掉大半，尤其是那些「当初折腾很久、之后再没碰过」的设置。这里的做法是先把四类来源全部读出来落成文档，再把可脚本化的部分固化成幂等脚本，把不可脚本化的部分列成手工清单。

## 目录结构

```
.
├── macos-settings-inventory.md   设置清单正文，采集结果与解读
├── display.conf.example          屏幕标识配置模板
└── scripts
    ├── 00-collect.sh             只读采集快照，供将来 diff
    ├── 01-backup.sh              备份关键 plist 与配置文件
    ├── 02-apply-display.sh       恢复多屏布局（displayplacer）
    ├── 03-apply-system-prefs.sh  恢复系统偏好（defaults）
    ├── 04-restore-app-configs.sh 恢复第三方工具配置
    └── 05-reinstall-toolchain.sh 重装命令行工具链与编辑器扩展
```

## 用法

旧机器上，先采集与备份：

```bash
chmod +x scripts/*.sh
./scripts/00-collect.sh      # 生成 snapshots/<时间戳>/，只读
./scripts/01-backup.sh       # 生成 backups/<时间戳>/，只做复制
```

把整个目录（含 `backups/`）带到新机器，然后按顺序执行：

```bash
./scripts/05-reinstall-toolchain.sh    # 装工具链，并打印需手动安装的应用清单
./scripts/04-restore-app-configs.sh    # 恢复第三方工具配置
./scripts/03-apply-system-prefs.sh     # 恢复系统偏好，先用 --dry-run 看一遍
cp display.conf.example display.conf   # 填入本机屏幕标识
./scripts/02-apply-display.sh          # 恢复屏幕布局
```

顺序不能颠倒。`04` 依赖应用已安装，`02` 依赖 BetterDisplay 一类工具已经把 HiDPI 模式注入出来，否则目标分辨率不存在，写入会失败。

## 安全说明

`backups/` 与 `snapshots/` 里是从本机导出的真实配置，包含机器标识、账号痕迹、应用内部状态，已在 `.gitignore` 中排除，不要提交到任何公开仓库。

`02-apply-display.sh` 需要的屏幕 UUID 属于硬件标识，本仓库里用占位符表示，实际值通过 `displayplacer list` 自行获取后写进 `display.conf`，该文件同样已被 `.gitignore` 排除。

## 依赖

| 工具 | 用途 | 是否必需 |
| --- | --- | --- |
| [displayplacer](https://github.com/jakehilborn/displayplacer) | 命令行设置多屏分辨率与相对位置 | `02` 必需，非 Homebrew 分发，需手动放入 `~/bin` |
| [BetterDisplay](https://github.com/waydabber/BetterDisplay) | 为不支持 HiDPI 的外接屏注入 HiDPI 模式 | 外接屏要 HiDPI 时必需，付费 |
| [Mac Mouse Fix](https://macmousefix.com) | 第三方鼠标的指针加速与滚动优化 | 用第三方鼠标时推荐 |
| [Karabiner-Elements](https://karabiner-elements.pqrs.org) | 键位改写，需批准 DriverKit 系统扩展 | 需要改键时必需 |
| Homebrew | 命令行工具链 | `05` 必需 |

## 授权

MIT
