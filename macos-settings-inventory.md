# macOS 设置清单

采集方式：`defaults read` / `system_profiler` / `ioreg` / `displayplacer list` / 配置文件直读
采集环境：MacBook Pro（Apple Silicon M 系列，18 核，48 GB），macOS 27.0

本文只记录实际读到的值。凡是读取不到或需要在图形界面确认的项，均在对应位置标注，不做推断填充。机器序列号、硬件 UUID、主机名等身份标识已移除，屏幕 UUID 以占位符表示。

---

## 一、系统底座

| 项目 | 值 |
| --- | --- |
| 机型 | MacBook Pro，Apple Silicon |
| 芯片 | M 系列，18 核（6 能效 + 12 性能），GPU 20 核 |
| 内存 | 48 GB |
| 系统 | macOS 27.0 |
| 语言与区域 | zh-Hans-CN，AppleLocale = zh_CN |
| 外观 | 深色模式（AppleInterfaceStyle = Dark） |
| 默认网页搜索 | 百度（`NSPreferredWebServices` → `NSWebServicesProviderWebSearch` = com.baidu.www） |
| 系统字体尺寸 | UIPreferredContentSizeCategoryName = UICTContentSizeCategoryXXL，辅助功能 FontSizeCategory global = XL |
| 登录 Shell | /bin/zsh |

`NSPreferredWebServices` 这一项容易被误认为浏览器内部设置。它写在全局域 `.GlobalPreferences.plist` 里，是系统级的「首选网页服务」注册表，Safari 的搜索栏、Spotlight 里的网页搜索入口、以及部分调用系统搜索服务的 App 都读它。这也是为什么它会出现在系统偏好的盘点结果里，而不是只出现在 Safari 的配置里。

---

## 二、显示器配置

### 2.1 当前物理连接

| 屏幕 | 面板信息 | 当前模式 | 位置 |
| --- | --- | --- | --- |
| 内建屏 | Liquid Retina XDR，原生 3024×1964，支持 ProMotion 120Hz | 1352×845 HiDPI @ 120Hz，8 bit | Origin (0,0)，主显示器 |
| 外接屏 | 27 寸 QHD 面板，EDID 标称 2560×1440，2020 年出厂 | 1600×900 HiDPI @ 60Hz（实际扫描 3200×1800），8 bit | Origin (-577,-900) |

屏幕唯一标识在脚本里用来定位屏幕，换机或重装后会变化，需要用 `displayplacer list` 重新读取。本文以占位符表示：

- 内建屏 Persistent ID：`<INTERNAL_DISPLAY_UUID>`
- 外接屏 Persistent ID：`<EXTERNAL_DISPLAY_UUID>`

外接屏的 Origin 为负值，表示它被摆在内建屏的左上方，两块屏在坐标系里错位排列而非水平并排。

内建屏自动亮度为开启状态，外接屏无自动亮度能力，也不支持 HDR。

### 2.2 HiDPI 的实现方式

外接屏在系统里显示的名字带有 HiDPI 后缀，这不是面板自带能力，而是 BetterDisplay 对该型号做了 HiDPI 覆盖。相关键值（覆盖标识形如 `v<vendorID>m<modelID>`）：

| 键 | 值 | 含义 |
| --- | --- | --- |
| `overrideDefaultResolutionHiDPI@v<vendor>m<model>` | 1 | 强制为该型号注入 HiDPI 模式 |
| `overrideDefaultResolution@v<vendor>m<model>` | 0 | 不覆盖默认分辨率本身 |
| `overrideNativeResolution@v<vendor>m<model>` | 0 | 不覆盖原生分辨率 |
| `smoothScaling@v<vendor>m<model>` | 0 | 平滑缩放关闭 |
| `manualResolutions@v<vendor>m<model>` | 0 | 不启用手动分辨率列表 |
| `resolutionScaleLimit@Display:<n>` | 0 | 不限制缩放范围 |
| 分辨率菜单筛选 | `16:9` + `60Hz` + `10bit` + `HiDPI` | 菜单只列符合这四个标签的模式 |

配套会在 `/Library/ColorSync/Profiles/Displays/` 下生成一份带 HiDPI 后缀的 ICC 描述文件。

因此外接屏的清晰度依赖 BetterDisplay 常驻运行。若卸载或未授权，外接屏会掉回非 HiDPI 的 1920×1080 或 2560×1440 模式。这一层依赖必须写进迁移文档，否则新机器上恢复布局时会因为目标模式不存在而失败，且失败原因不容易定位。

### 2.3 虚拟屏

BetterDisplay 中保留了一个虚拟显示器 `Virtual Display`（默认 1920×1080 @ 60Hz）与一条 `Generic Display`（1440p）记录，当前均为未连接状态。

菜单栏结构做过定制：亮度、分辨率、虚拟屏连接放在一级菜单（`less`），DDC 调整、DDC 输入切换、刷新率、镜像、虚拟屏管理、XDR 预设收进二级菜单（`more`），并开启了虚拟屏高级设置与分辨率子菜单选项。自动更新检查关闭。

### 2.4 开机自动应用布局

登录时由一个用户级 LaunchAgent 执行布局恢复脚本，脚本先 sleep 5 秒等显示器就绪，再调用 `displayplacer`。

这里有一个实践中踩到的问题：脚本里硬编码的外接屏 origin 与当前实际布局不一致（脚本写 `-1440`，实际为 `-900`），说明布局在某次调整后没有同步回脚本。这类偏差不会报错，只会让开机后的屏幕位置和手动调整过的位置对不上。盘点时应当用 `displayplacer list` 的实际输出与脚本内容逐项对照，以实际值为准。

`displayplacer` 是独立二进制，不通过 Homebrew 分发，重装系统后需要单独补回。

---

## 三、鼠标与触控板

### 3.1 外接设备

HID 层枚举到内建键盘触控板、一只第三方 USB 鼠标、一把第三方 USB 键盘，以及 Karabiner 的虚拟键盘设备 `Karabiner DriverKit VirtualHIDKeyboard`。

第三方鼠标与键盘的存在，是 Mac Mouse Fix 与 Karabiner-Elements 都在跑的直接原因。macOS 对非 Apple 鼠标的指针加速曲线处理得不好，对非 Apple 键盘的 Caps Lock 行为也和内建键盘不一致，这两个工具分别补这两块。

### 3.2 系统层鼠标与触控板

| 设置 | 值 |
| --- | --- |
| 轻点来点按（tapBehavior，currentHost） | 1，开启 |
| 用力点按 forceClick | 1，开启 |
| 触控板点按力度 First/SecondClickThreshold | 均为 1（中档） |
| 辅助点按 | 开启（`TrackpadRightClick = 1`，角落辅助点按关闭） |
| 三指拖移 | 0，关闭 |
| 三指轻点 | 0，关闭 |
| 双指双击（智能缩放） | 1，开启 |
| 双指从右边缘划入 | 3（通知中心） |
| 三指 / 四指 / 五指手势 | 均为 2，即标准的调度中心、App Exposé、启动台、显示桌面一组手势 |
| 惯性滚动、旋转、缩放、双指横向滚动 | 全部开启 |
| 掌托检测 HandResting | 1，开启 |
| 接入鼠标时禁用触控板 | 0，不禁用 |
| 滚动方向 swipescrolldirection | 未写入，走系统默认（自然方向） |
| 鼠标指针速度 com.apple.mouse.scaling | 未写入，说明鼠标指针速度已交由 Mac Mouse Fix 接管 |

盘点这一块最容易犯的错是只读 `defaults read -g`。鼠标的 `tapBehavior` 和大半触控板手势都写在 `defaults -currentHost read -g` 这一层，只读普通域会得出「用户从没改过鼠标设置」的错误结论。

`com.apple.driver.AppleBluetoothMultitouch.mouse` 域里还留着 Magic Mouse 的单键模式、双指横扫等配置，但当前没有 Magic Mouse 连接，属于历史残留值，迁移时可以不管。

### 3.3 Mac Mouse Fix

配置文件：`~/Library/Application Support/com.nuebling.mac-mouse-fix/config.plist`，configVersion 24。

指针：

| 项 | 值 |
| --- | --- |
| useSystemAcceleration | false，不用系统加速曲线 |
| acceleration | 0.6875 |
| sensitivity | 1 |

滚动：

| 项 | 值 |
| --- | --- |
| reverseDirection | true，反转滚动方向 |
| smooth | high，平滑度最高 |
| speed | high，速度最高 |
| trackpadSimulation | true，模拟触控板滚动 |
| precise | false |
| 修饰键：水平滚动 | 131072（Shift） |
| 修饰键：精确滚动 | 524288（Option） |
| 修饰键：快速滚动 | 262144（Control） |
| 修饰键：缩放 | 1048576（Command） |

按键映射（当前生效的 Remaps，共 7 条）：

| 触发 | 效果 |
| --- | --- |
| 中键（button 3）单击 | symbolicHotkey variant 70 |
| 侧键（button 4）单击 | symbolicHotkey variant 70 |
| 按住 button 4 + 滚动 | fourFingerPinch 手势 |
| 按住 button 4 + 拖动 | threeFingerSwipe，切换桌面空间 |
| 侧键（button 5）单击 | smartZoom 智能缩放 |
| 按住 button 5 + 滚动 | zoom 缩放 |
| 按住 button 5 + 拖动 | twoFingerSwipe |

`symbolicHotkey variant 70` 是 Mac Mouse Fix 内部引用的系统热键编号，落在调度中心一类的窗口管理功能上，确切名称以 Mac Mouse Fix 面板显示为准。

其他：菜单栏图标关闭，按键与滚动的 kill switch 均未启用，拖动时不锁定指针，自动更新检查开启但不检查预发布版本。

---

## 四、键盘与快捷键

### 4.1 系统键盘设置

| 设置 | 值 |
| --- | --- |
| AppleKeyboardUIMode | 0，全键盘控制关闭 |
| 按键重复 KeyRepeat / InitialKeyRepeat | 未写入，系统默认 |
| ApplePressAndHoldEnabled | 未写入，长按弹出重音字符为默认行为 |
| F 键行为 fnState | 未写入，F1–F12 默认为媒体功能键 |
| 修饰键重映射 | 无自定义映射（`com.apple.keyboard.modifiermapping.*` 与 `AppleModifierMapping` 均为空） |
| 自动大写 NSAutomaticCapitalizationEnabled | 1，开启 |
| 句号快捷输入 NSAutomaticPeriodSubstitutionEnabled | 1，开启 |
| 智能引号 / 破折号 / 拼写自动修正 | 未写入，系统默认 |
| 智能引号样式 | 双引号 “abc”，单引号 ‘abc’ |
| 文本替换 | 一条自定义缩写替换 |
| 双击标题栏 | AppleMiniaturizeOnDoubleClick = 0，不最小化 |

### 4.2 输入法

启用中的输入源：ABC 键盘布局（KeyboardLayout ID 252）、系统简体拼音（`com.apple.inputmethod.SCIM.ITABC`）、字符检视器、长按输入。当前选中为简体拼音。没有安装任何第三方输入法（`/Library/Input Methods` 与 `~/Library/Input Methods` 均为空）。

输入源数组不建议用脚本写。直接改 `com.apple.HIToolbox` 的 `AppleEnabledInputSources` 有可能被系统在下次登录时覆盖回默认，稳妥做法是在图形界面添加。

### 4.3 系统快捷键实际状态

以下来自 `com.apple.symbolichotkeys`，只列出被显式写入的条目。未出现在此表中的系统快捷键（含截屏的 Shift-Cmd-3/4/5 一组）都保持出厂默认。

| 编号 | 状态 | 组合键（由参数解出） | 对应功能 |
| --- | --- | --- | --- |
| 60 | 启用 | Control + Space | 选择上一个输入源 |
| 61 | 启用 | Control + Option + Space | 选择输入法菜单中的下一个输入源 |
| 64 | 启用 | Command + Space | Spotlight 搜索 |
| 65 | 启用 | Command + Option + Space | 访达搜索窗口 |
| 79 / 80 | 启用 | 默认组合（Control + ← / →） | 切换到左侧 / 右侧桌面空间 |
| 81 / 82 | 启用 | 默认组合（Control + ↑ / ↓） | 上 / 下方向的空间切换 |
| 164 | 禁用 | 参数已清空为 65535 | 快速备忘录一类的功能键，已关掉 |
| 15–26 | 全部禁用 | 无 | 辅助功能一组（缩放、反转颜色、对比度增减、VoiceOver 等），成组关闭 |

参数格式为 `(字符, keycode, 修饰键掩码)`。修饰键掩码按位相加：Shift 131072、Control 262144、Option 524288、Command 1048576。例如 `(32, 49, 262144)` 即 Control + Space。

编号 15–26 与 164 的功能归属采用社区通行的映射关系，未从系统面板逐条核对，若要精确对照请以「系统设置 → 键盘 → 键盘快捷键」面板为准。可以确定的事实是：这批编号被显式写成 `enabled = 0`，属于人为关闭而非默认状态。

这里要区分两种「没开」：键值完全不存在，意味着从未设置过、走系统默认；键值存在且为 `enabled = 0`，才是主动关掉的。盘点时把二者混为一谈，会让恢复脚本把大量默认值硬编码进去。

### 4.4 Karabiner-Elements

配置文件：`~/.config/karabiner/karabiner.json`，单一 profile，菜单栏显示图标，虚拟键盘类型 ansi。

`simple_modifications` 为空，没有做键位互换。全部逻辑集中在两条 complex 规则上，实现的是把 Caps Lock 改造成一个只影响字母的大写锁定开关：

第一条规则用变量 `caps_lock_on` 记录状态，按一次置 1，再按一次置 0，Caps Lock 本身不再向系统发送原生的大写锁定信号。

第二条规则在 `caps_lock_on = 1` 期间，把 a 到 z 共 26 个键（无论是否同时按 Shift）全部改写为「带 left_shift 的同键」，从而输出大写字母。

这套做法的效果是：大写锁定只影响字母键，不受输入法状态干扰，也不会触发系统原生 Caps Lock 在中英文之间切换的行为。代价是配置文件里要为 26 个字母各写一条 manipulator，文件较长但逻辑重复，可以脚本生成。

时序参数全部为默认值：同时按键判定 50ms，延迟动作 500ms，单独按键判定 1000ms，长按判定 500ms。

### 4.5 应用级全局热键

| 应用 | 热键 | 说明 |
| --- | --- | --- |
| iTerm2 | Option + Space（HotkeyCode 49，Modifiers 524576） | 呼出热键窗口，配置里已迁移为多热键窗口模式 |
| 辅助功能阅读器 | Command + keyCode 53 | `com.apple.universalaccess` 中记录的「在阅读器中查看」 |

应用级热键不在 `symbolichotkeys` 里，必须逐个应用去它自己的偏好域里找。这也是为什么盘点脚本要单独读一遍第三方工具的 plist，只读系统域会漏掉全部应用级热键。

---

## 五、桌面、Dock 与截屏

| 项目 | 值 |
| --- | --- |
| Dock 图标尺寸 tilesize | 19，接近最小 |
| Dock 其余设置（自动隐藏、放大、位置、显示最近使用等） | 未写入，全部默认，位置在底部 |
| 触发角：右下 | 14 |
| 触发角：其余三角 | 未设置 |
| 菜单栏时钟 | 显示星期与 AM/PM，不显示日期 |
| 桌面图标视图 | 图标 88px，文字 15px，不排列（arrangeBy = none），显示图标预览，不显示项目信息 |
| 访达默认图标视图 | 图标 64px，按名称排列，文字 12px，显示项目信息 |
| 访达侧边栏 | FK_AppCentricShowSidebar = 1，显示 |
| 提示音闪屏 | com.apple.sound.beep.flash = 0，关闭 |
| 弹簧加载 | 开启，延迟 0.5 秒 |

截屏域 `com.apple.screencapture` 里只有一个分析时间戳，没有写入保存位置、格式、是否带阴影、是否显示缩略图等任何自定义项。也就是说系统截屏完全是出厂配置：保存到桌面、PNG 格式、带窗口阴影、右下角显示浮动缩略图。

### 5.1 截图实际由 Snipaste 承担

日常截图不走系统的 Shift-Cmd-3/4/5，而是用 Snipaste。这一点决定了两件事：系统截屏设置保持默认即可，不需要迁移；而 Snipaste 一旦缺失或未授权，截图能力直接归零。

这里有一个值得单独记下来的坑。Snipaste 是 Qt 应用，真实设置写在家目录的 `~/.snipaste/config.ini`，不在 `~/Library/Preferences/com.Snipaste.plist`。plist 里只有四个 macOS 通用的界面状态键（菜单栏图标位置、保存面板尺寸与展开状态、上次浏览目录的 bookmark），没有任何业务配置。只读 plist 会得出「用户没改过 Snipaste」的错误结论，而实际上快捷键可能全被改写过。

定位第三方应用真实配置的通用方法：

```bash
lsof -p "$(pgrep -f Snipaste | head -1)" | grep -iE "\.ini|\.conf|\.json|Preferences"
find ~ -maxdepth 4 -iname "*snipaste*"
```

关键是搜索范围要包含家目录根层。macOS 应用的惯例位置是 `~/Library` 下的三处（`Preferences`、`Application Support`、`Containers`），但跨平台框架写的应用经常沿用 Unix 习惯，把配置放在 `~/.appname/`，只按 macOS 惯例搜索必然漏掉。

`config.ini` 的结构：

| 段 | 键 | 含义 | 迁移价值 |
| --- | --- | --- | --- |
| General | first_run | 是否完成首次运行引导 | 无 |
| General | start_on_boot | 开机自启 | 有 |
| General | last_save_folder | 上次另存为目录，随使用变化 | 无 |
| General | read_tips | 已读提示编号 | 无 |
| Hotkey | snip | 开始截图 | 有 |
| Hotkey | snip_and_copy | 截图并复制 | 有 |
| Hotkey | paste | 贴图 | 有 |

快捷键的值是 Qt `QKeySequence` 整数，高位为修饰键掩码，低位为 `Qt::Key` 值。每项写两个数字，第一个是主快捷键，第二个的低位常为 0、1 这类非法键值，属于未设置的副键位槽。掩码对照：Shift `0x02000000`、Control `0x04000000`、Alt `0x08000000`、Meta `0x10000000`，可按位相加，例如 `0x06000041` 即 Shift + Control + A（`0x41` = `Qt::Key_A`）。

解读时有一处不能想当然：Qt 在 macOS 上默认把 `ControlModifier` 映射到 Command 键，所以配置里写 Control 的位，界面上通常显示为 Command。这层映射取决于应用有没有设置 `AA_MacDontSwapCtrlAndMeta`，从配置文件本身无法确认，最终组合应以应用自己的偏好面板为准。能确定的只是这些键位被显式改过、与默认值不同。

| 项目 | 情况 |
| --- | --- |
| 真实配置 | `~/.snipaste/config.ini`，含快捷键、开机自启、上次保存目录 |
| 偏好域 | `com.Snipaste`，仅窗口与菜单栏状态，无业务配置 |
| 沙盒容器 | 无，`~/Library/Containers` 下没有对应目录，属于非沙盒分发版本 |
| 截图历史 | `~/.snipaste/history/`，`.sp1` 格式，可达数十 MB，内含历史截图的实际画面 |
| 依赖权限 | 屏幕录制（截图取像必需）、辅助功能（贴图窗口置顶与取色必需） |
| 迁移动作 | 恢复 `config.ini` 并重装后手工授予上述两项权限 |

`01-backup.sh` 与 `04-restore-app-configs.sh` 已把 `config.ini` 纳入备份与恢复链路，`00-collect.sh` 也会把它打进快照。`history/` 目录故意不备份：它体积大，且内容是历史截图的真实画面，属于内容而非配置，纳入备份等于把工作内容一起复制走。这条边界在设计备份脚本时要明确划清。

Snipaste 与系统截屏不冲突：系统那套快捷键仍然可用，只是日常不走它。贴图这类能力是系统截屏没有的，也是保留它的主要原因。

盘点截图工具时还有个反直觉的点：`com.apple.screencapture` 域干净不代表用户没有截图习惯，恰恰可能说明截图完全由第三方工具接管。这两种情况的迁移动作完全不同，所以要把「系统截屏为默认」和「第三方工具承担截图」这两条同时写进文档。

---

## 六、设置相关的工具链

| 软件 | 作用 | 配置位置 | 依赖的系统权限 |
| --- | --- | --- | --- |
| BetterDisplay | 外接屏 HiDPI 覆盖、虚拟屏、DDC 亮度控制 | `~/Library/Preferences/pro.betterdisplay.BetterDisplay.plist` | 屏幕录制（部分虚拟屏能力） |
| Mac Mouse Fix | 第三方鼠标的指针加速、滚动平滑、侧键映射 | `~/Library/Application Support/com.nuebling.mac-mouse-fix/config.plist` | 辅助功能、输入监控 |
| Karabiner-Elements | Caps Lock 改造为纯大写锁定 | `~/.config/karabiner/karabiner.json` | 输入监控 + DriverKit 系统扩展 |
| Karabiner-EventViewer | 键位调试，查看原始键码 | 同上套件 | 输入监控 |
| Snipaste | 截图与贴图 | `~/.snipaste/config.ini` 为真实配置，plist 仅窗口状态 | 屏幕录制、辅助功能 |
| uTools | 启动器与工具箱 | `~/Library/Application Support/uTools/`（Electron 结构） | 辅助功能 |
| displayplacer | 命令行设置多屏布局 | 独立二进制，置于 `~/bin` | 无 |
| iTerm2 | 终端，Option+Space 呼出 | `~/Library/Preferences/com.googlecode.iterm2.plist` | 完全磁盘访问（按需） |

这几个工具都依赖隐私权限才能生效。系统的 TCC 数据库受 SIP 保护无法读取，因此无法导出实际授权列表，重装后需要在「系统设置 → 隐私与安全性」的辅助功能、输入监控、屏幕录制三处手工重新勾选。Karabiner 还要额外在「隐私与安全性 → 通用」批准 DriverKit 系统扩展并重启，之后虚拟键盘设备才会出现。

### 命令行工具链

Homebrew 位于 `/opt/homebrew`。功能性包：htop、vim、pandoc、node、pv、p7zip、unar、squashfs、osx-cpu-temp、cliclick、tesseract 与 tesseract-lang、sqlite、openssl@3、libsodium。其余为依赖链。

值得注意的是 `brew list --cask` 为空，也就是全部图形应用都是手动安装或从 App Store 获取的，重装时无法用一条 brew 命令批量恢复。盘点时如果只导出 brew 清单就以为万事俱备，恢复阶段会发现应用一个都没装上。

### 编辑器扩展

VS Code 扩展：Python 全套（python、pylance、debugpy、python-envs）、drawio 两个（vscode-drawio、drawio-preview）。

Chrome 扩展在当前权限下无法枚举 `~/Library/Application Support/Google/Chrome/`，需要在 `chrome://extensions` 页面自行导出清单。这类读不到的项应当在文档里如实标注，不要留空也不要凭印象填写。

---

## 七、开机项与 Shell 环境

### 7.1 盘点方法

开机自启分三处，必须全部检查：

| 位置 | 内容 | 处理原则 |
| --- | --- | --- |
| `~/Library/LaunchAgents` | 用户级，含自建脚本与部分应用的辅助进程 | 自建项要逐个 `plutil -p` 看清内容，这里常藏着显示器布局、定时同步一类的关键逻辑 |
| `/Library/LaunchAgents` | 系统级用户会话代理，多为软件更新器 | 可按需精简 |
| `/Library/LaunchDaemons` | 系统级守护进程，含安全与管控类组件 | 企业管控、安全合规类不要自行禁用 |

自建 LaunchAgent 是盘点中最容易漏掉、又最容易在换机后出问题的一类。它们不出现在「系统设置 → 通用 → 登录项」的常规列表里，内容也没有统一规范，只能逐个读 plist。本环境里就有一条负责恢复屏幕布局的自建项，它的存在直接决定了显示器配置能否在开机后自动生效。

### 7.2 本环境的自建项

| 类型 | 触发 | 说明 |
| --- | --- | --- |
| 显示布局恢复 | 登录时 | 执行布局脚本，日志落在脚本同目录 |
| 浏览器远程调试实例 | 登录时 | 检测调试端口是否可达，不可达则带调试参数启动浏览器 |
| 定时目录同步 | 每天固定时间 | rsync 一类的同步脚本，日志落在同步目录内 |
| 本地服务网关 | 登录时并保持存活 | 常驻本地端口的自建服务 |

`01-backup.sh` 会把整个 `~/Library/LaunchAgents` 目录复制进备份，但 `04-restore-app-configs.sh` 不自动 load 这些 plist。原因是路径与端口都可能变化，直接 load 容易起一堆报错进程。正确做法是恢复后逐个确认内容，再手动 `launchctl load`。

### 7.3 Shell 环境

`~/.zshrc` 中的自定义内容：跳转到访达当前目录的 `cdf` 函数、大小写不敏感的 tab 补全（`zstyle matcher-list`）、nvm 加载、若干工具链的 PATH、一个本地大模型的运行别名。

一个常见的积累问题：同一条 PATH 被不同安装器重复写入多次。迁移时值得顺手清理，去重不影响功能。`~/.zprofile` 里若还留着已不再使用的包管理器 PATH（如 MacPorts），也可以一并删掉。

---

## 八、脚本说明

| 脚本 | 用途 | 是否修改系统 |
| --- | --- | --- |
| `00-collect.sh` | 重新采集当前全部设置，输出带时间戳的快照，用于与本文档做 diff | 否，只读 |
| `01-backup.sh` | 把关键 plist 与配置文件复制到带时间戳的备份目录 | 否，只做复制 |
| `02-apply-display.sh` | 按 `display.conf` 中的标识与参数恢复多屏布局 | 是 |
| `03-apply-system-prefs.sh` | 恢复键盘、鼠标、触控板、Dock、触发角、快捷键、文本替换等系统偏好 | 是 |
| `04-restore-app-configs.sh` | 从备份目录恢复第三方工具配置 | 是 |
| `05-reinstall-toolchain.sh` | 重装 Homebrew 命令行包与 VS Code 扩展，并打印需手动安装的图形应用清单 | 是 |

新机器上的建议顺序：先跑 `05` 装工具链与应用，再跑 `04` 恢复各应用配置，然后 `03` 恢复系统偏好，最后 `02` 摆好屏幕布局。`01` 应该在旧机器上先跑一次并把备份目录带走。

### 已验证的部分

- `00-collect.sh` 与 `01-backup.sh` 已实跑通过，快照文件齐全，备份中 `04` 需要的每条路径均逐一校验存在。
- `02-apply-display.sh --list` 能正确读到全部屏幕与当前模式。
- `03-apply-system-prefs.sh --dry-run` 全部写入命令可正常展开。其中 `-dict-add` 的嵌套字典语法与文本替换的数组语法已在临时域上实测通过（`defaults write /tmp/test Key -dict-add ...` 写完读回验证结构，再删除），不会写坏偏好文件。
- `02` 的实际布局写入与 `03` 的真实写入未在采集机上执行，避免打断正在进行的工作。这两个脚本要在换机或重装后再跑。

### 脚本无法覆盖的部分

隐私权限授权（辅助功能、输入监控、屏幕录制）、Karabiner 的 DriverKit 系统扩展批准、BetterDisplay 的授权码、登录 Apple ID 与 iCloud、Chrome 扩展、系统字体尺寸、输入法添加、以及企业管控类客户端的重新注册，全部只能手工处理。这份清单本身也是交付物的一部分，比脚本更值得先写下来。

---

## 九、容易整批漏掉的设置

第一轮盘点按「`defaults` 域 + `~/Library` 目录」的思路扫描，结果漏掉了一整批设置。它们的共同特征是不在 `defaults` 体系内，或者不在 `~/Library` 下。这一节把它们单列出来，作为盘点时的补充检查项。

### 9.1 Shell 配置有四个位置

只看 `~/.zshrc` 会漏掉 PATH 设置。完整清单是 `~/.zshenv`（每次调用 zsh 都读，常被用来设 PATH）、`~/.zprofile`（登录 shell）、`~/.zshrc`（交互式 shell）、`~/.profile`（非 zsh 场景的兜底）。四个都要看，并且它们之间常有重复的 PATH 写入，迁移时值得去重。

### 9.2 git 全局配置与全局 hooks

`~/.gitconfig` 里除了 `user.name` / `user.email`，要特别注意 `core.hooksPath`。它指向一个全局 hooks 目录，对本机所有仓库生效，很容易被忽略：

```bash
git config --global core.hooksPath          # 看是否设了全局 hooks
ls -1 "$(git config --global core.hooksPath)"
```

托管环境或企业设备上，这个目录里可能部署着统一的 `pre-commit` / `pre-push`。读一遍它们的内容是有必要的，因为 `pre-push` 完全有能力把远端地址上报给外部程序，或在特定条件下以非零退出码直接阻止推送。这类 hook 通常还会把调用转发给仓库本地的同名 hook，所以不会覆盖项目自己的配置，存在感很低。

企业设备上用 git 前，建议先确认这一项。

另外一个实践要点：如果全局 `user.email` 是工作邮箱，推送个人仓库前要在仓库内用 `git config user.email` 覆盖，否则工作邮箱会永久留在公开提交历史里。

### 9.3 系统扩展

```bash
systemextensionsctl list
```

DriverKit 与网络扩展都在这里。改键工具依赖的虚拟 HID 驱动属于 DriverKit 类，不批准则改键完全不生效。系统扩展无法脚本恢复，必须在「系统设置 → 通用 → 登录项与扩展」逐个批准，批准后通常需要重启。

### 9.4 电源与睡眠

这组设置只能用 `pmset` 读写，完全不在 `defaults` 体系内，是最容易整批漏掉的一类：

```bash
pmset -g custom
```

接电源与电池两套参数独立。常见的自定义项有 `displaysleep`（显示器休眠分钟数，0 为永不）、`sleep`（系统睡眠，0 为永不）、`powermode`（0 普通 / 2 高功率）、`lessbright`、`womp`（网络唤醒）、`disksleep`、`powernap`、`hibernatemode`。

恢复需要 `sudo pmset -c displaysleep 0 sleep 0` 这类命令，带管理员权限，所以脚本只做导出留档，由人工对照恢复，不自动写回。

### 9.5 默认应用关联

`~/Library/Preferences/com.apple.LaunchServices/com.apple.launchservices.secure.plist` 记录所有自定义的文件类型与 URL scheme 关联，条目数可达数十条：

```bash
plutil -p ~/Library/Preferences/com.apple.LaunchServices/com.apple.launchservices.secure.plist \
  | grep -cE "LSHandlerContentType|LSHandlerURLScheme"
```

内容通常分三类：开发工具自动注册的一批 URL scheme、各类工具注册的自定义 scheme、以及默认浏览器相关的几条（`com.apple.default-app.web-browser`、`http`/`https`、`public.html`）。

这个 plist 可以备份，但不建议直接覆盖到新系统。里面的 handler 与具体应用版本、安装路径相关，跨机器替换容易出现关联指向失效。更稳的做法是留档参考，重装后手工重设默认浏览器等少数关键项。

### 9.6 打印机与自装字体

```bash
lpstat -p                    # 打印机队列
ls -1 ~/Library/Fonts        # 用户级自装字体
```

打印机的用户级选项在 `~/.cups/lpoptions`，队列本身需要重新添加，脚本只导出清单留档。

字体容易被忽略但影响直接：用自装字体排版过的文档，在缺字体的新机器上会回退显示。

不过字体的备份策略要和其他配置区别对待。用户字体目录里常混着企业内部授权字体或商业授权字体，而备份目录存在被提交到仓库、同步到网盘或转交他人的可能，把字体文件放进去等于让授权字体跟着外流。因此 `01-backup.sh` 默认只导出文件名清单 `fonts-list.txt`，不复制字体本体；确实需要连字体一起迁移时才显式开启：

```bash
BACKUP_FONTS=1 ./scripts/01-backup.sh
```

`.gitignore` 里也一并排除了 `fonts/` 目录与常见字体扩展名（`.ttf`、`.ttc`、`.otf`、`.woff`、`.woff2`、`.dfont`、`.suit`），作为第二道防线，避免开了开关之后误提交。

只留清单的代价是新机器上要按清单重新获取字体，但清单本身足以说明缺哪些字体、从哪里补。

### 9.7 家目录点目录的整体边界

`ls -1d ~/.[a-zA-Z]*` 通常能列出几十个点目录，配置与数据混在一起，不能整体打包备份。

值得备份的是承载人工设定的部分：`.gitconfig`、`.git-hooks`、四个 shell 配置、`.config`、`.vim`，以及前面提到的 `~/.appname/` 形式的第三方配置。`.ssh` 含私钥，应单独加密保管，不要放进普通备份目录。

不应备份的是数据与缓存，这类目录往往体积巨大（模型权重、包管理器缓存、浏览器快照、虚拟环境动辄数 GB 到数十 GB），且都能重新生成或下载。

判断标准就一条：能被重新生成或重新下载的不备份，只记录清单；承载人工设定的才备份。按体积排序看一遍很有帮助：

```bash
ls -1d ~/.[a-zA-Z]* | while read -r p; do
  printf "%-8s %s\n" "$(du -sh "$p" 2>/dev/null | cut -f1)" "$(basename "$p")"
done | sort -k2
```
