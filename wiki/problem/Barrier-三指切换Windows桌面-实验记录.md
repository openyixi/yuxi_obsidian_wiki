# Barrier：三指切换 Windows 虚拟桌面（实验中）

> 日期：2026-11-14。当前状态：用户已反馈能触发 Windows 桌面切换，但有明显延时；已调整延迟参数，改善程度待确认。手势开关已持久保存为开启，未开启登录启动。
> 下文按时间保留实验与排障过程，早期“默认关闭”“待验证”描述属于当时状态。

关联：[[Barrier-Mac控制Windows-排障修复与使用注意事项]]。

## 目标和方案

暂按“三指左右滑动切换 Windows 虚拟桌面”实现。若想要的是应用切换，则应改为 Alt+Tab，不能混为一谈。

Barrier 不能直接把 macOS 的三指桌面手势变成 Windows 原生手势。本次方案是在 Mac 用 Hammerspoon 识别三指水平移动，再发送快捷键。

- Windows 切换虚拟桌面的快捷键：Win+Ctrl+左/右方向键。
- 现有映射为 Option→Win、Command→Alt，因此发送 Mac 的 Ctrl+Option+左/右方向键，经 Barrier 转发。
- 用 Barrier INFO 日志中的屏幕切换记录判断当前控制的是 Windows 还是 Mac。
- 只在 Windows 屏幕 `zhangyuxi` 或 `zyx` 活跃且功能手动开启时拦截三指手势；回到 Mac 时放行原手势。
- 左滑发送“下一个（右侧）桌面”，右滑发送“上一个（左侧）桌面”，采用类似 Mac 自然滑动的方向；需真实操作确认是否符合习惯。
- Windows 至少已有两个虚拟桌面时才能验证切换，不能把只有一个桌面的“没有变化”判为转发失败。

## 已完成

1. 安装 Hammerspoon 1.1.1，安装包 SHA256 与 GitHub 发布元数据一致：`11bb1c90faf5427f37c7bd4fe7eab9774ae43e1d5cb020c5b3088dac32849efa`。
2. 新建配置 `~/.hammerspoon/init.lua`，此前该目录没有现成用户配置。
3. 编写三指识别、一次手势只触发一次、远端屏幕判断和手动开关。
4. 编译专用按键发送器，通过 HID 事件层发送，适配 Barrier 的事件捕获位置。
5. Hammerspoon 本地接口确认脚本加载，状态为 `enabled=false`、`remote=false`、当前屏幕为 Mac。

## 文件位置

| 用途 | 路径 |
| --- | --- |
| Hammerspoon 入口 | `/Users/zhangyuxi/.hammerspoon/init.lua` |
| 手势桥接脚本 | `/Users/zhangyuxi/barrier-gestures/barrier-gestures.lua` |
| 按键发送器源码 | `/Users/zhangyuxi/barrier-gestures/barrier-desktop-key.c` |
| 编译后的发送器 | `/Users/zhangyuxi/barrier-gestures/barrier-desktop-key` |
| 屏幕状态来源 | `/Users/zhangyuxi/barrier-repair-20261114/barrier.log` |

## 初始版本的验证步骤（历史记录）

当前系统提示 Hammerspoon 没有“辅助功能”权限。需要在“系统设置 → 隐私与安全性 → 辅助功能”开启 Hammerspoon；若系统要求认证，由用户完成。

然后：

1. 打开 Hammerspoon 菜单栏的 `↔︎` 菜单，开启 `Windows gestures`。
2. 鼠标移到 Windows；菜单里的 `Current screen` 应为 `zhangyuxi`。
3. 先测试菜单提供的前后桌面操作，判断快捷键转发链路。
4. 再三指左右滑动，检查 Windows 是否切换、Mac 是否同时误切换。
5. 将鼠标移回 Mac，验证原三指手势仍正常。
6. 若无反应，检查菜单里的手势事件数和三指计数，以区分“未识别手势”与“快捷键没有到达 Windows”。

当时尚未完成端到端验证；后续已改为底层读取器并确认能触发切换，见文末续查记录。Mac 本地手势是否完全不受影响仍需实际确认。系统设置中的原始三指手势未修改。

## 停用与后续维护

- 菜单选择 `Windows gestures: OFF` 或 `Stop gesture bridge`；也可退出 Hammerspoon。
- 未开启登录自动运行。最初版本重载默认 OFF；后续已改为保存开关状态，当前为 ON。
- 若 Barrier 日志路径或客户端屏幕名改变，需要更新脚本。
- 新增 Windows 后，需要同时添加 Barrier 的按键映射和手势脚本中的客户端名。
- 本方案通过快捷键切换，不是 Windows 原生触控手势协议，也不提供跟手动画进度。

## 参考

- [Windows 官方快捷键](https://support.microsoft.com/en-us/accessibility/windows/keyboard-shortcuts-in-windows)
- [Hammerspoon 事件与触控信息接口](https://www.hammerspoon.org/docs/hs.eventtap.event.html)
- [Barrier 手势支持讨论](https://github.com/debauchee/barrier/discussions/1446)

## 续查：三指滑动没有作用

用户再次反馈三指左右滑无效后，读取到的实际状态是：`enabled=false`、`accessibility=false`、`tapEnabled=false`，手势事件数为 0。这说明当时手势链路根本未启动，不能据此认定 Windows 或 Barrier 快捷键转发失败。

辅助功能页面随后已显示 Hammerspoon 开启，但旧进程仍报告没有权限。重启 Hammerspoon 后再次验证：

```text
accessibility = true
enabled = true
tapEnabled = true
```

已将开关改为通过 Hammerspoon 设置项 `barrierWindowsGesturesEnabled` 持久保存，并设为开启；因此前文“重载后默认 OFF”的描述只适用于最初实验版。仍未启用登录自动运行。

此时尚需用户实际滑动，验证三指事件识别、桌面切换和本地手势不受影响。Windows 至少需有两个虚拟桌面。

## 续查：接口只返回一根手指

在权限、开关和监听器均正常后，用户再次测试，诊断记录为：

- 915 个事件；
- 高层 `getTouches()` 仅返回 0 或 1 个接触点；
- `triples=0`、`dispatches=0`；
- 已有 Windows 控制期间的事件，说明不能只归因于没有进入 Windows。

因此改为本地 `trackpad-frames` 读取器，通过系统 `MultitouchSupport` 接触帧回调读取指数量和坐标，再交给 Hammerspoon 判断三指水平位移。源码及程序位于 `/Users/zhangyuxi/barrier-gestures/trackpad-frames.c` 和同目录 `trackpad-frames`。该接口是系统私有接口，系统升级后可能需要重新验证。

新版首次验证已连接到一个触控设备，并记录 `rawMaxFingers=3`、`rawTriples=56`，证明已绕过“只读到一根手指”的问题。按键发送器也已将修饰键事件改为 `kCGEventFlagsChanged`。

此时尚未确认端到端成功：已有原始三指数据，但 `dispatches` 当时仍为 0，需要用户在 Windows 控制状态下重新滑动，检查桌面快捷键是否真正执行及发送器退出状态。不能把“读到三指”写成“Windows 桌面已能切换”。

## 续查：能够切换，但有明显延时

用户反馈 Windows 三指动作已有明显延迟，说明端到端切换已可用。读取执行记录确认有 9 次快捷键发送，最近发送器退出码为 0、错误输出为空。

首次降低延迟的调整：

| 项目 | 调整前 | 调整后 |
| --- | --- | --- |
| 三指水平位移触发阈值 | 触控板宽度 12% | 5% |
| 触控帧输出最小间隔 | 15 毫秒 | 5 毫秒，仍受硬件实际帧率限制 |
| 每个按键事件的固定间隔 | 15 毫秒 | 3 毫秒 |
| 六个按键事件的总固定等待 | 约 90 毫秒 | 约 18 毫秒 |

保留一次手势只触发一次及水平位移大于垂直位移 1.5 倍的条件，以减少误触。

新增诊断：`lastTransportMs`（触控帧生成到 Hammerspoon 收到）、`maxTransportMs`、`lastRecognitionMs`（收齐三指到达到位移阈值）、`lastKeyTaskMs`（启动发送器到进程结束）。这些是 Mac 侧阶段耗时，不能直接等同于 Windows 画面变化的端到端延时。

编译和配置重载成功，底层读取器仍发现一个设备。调整后的实际手感需要用户再次测试；不能仅凭参数缩短就声称端到端延迟已解决。
