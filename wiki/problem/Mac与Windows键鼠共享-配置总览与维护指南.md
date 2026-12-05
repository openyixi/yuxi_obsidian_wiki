# Mac 与 Windows 键鼠共享：配置总览与维护指南

> 整理日期：2026-11-14。  
> 本文是本次 Barrier 修复、按键统一和三指手势的总入口。下方分别标明已确认结果和仍待验证的项目。

## 一、现在怎么用

| 操作 | 当前效果或约定 |
| --- | --- |
| 鼠标从 Mac 上边缘移出 | 进入 Windows `zhangyuxi` |
| 鼠标从 Windows 下边缘移出 | 返回 Mac |
| Mac Option | 对应 Windows Win |
| Mac Command | 对应 Windows Alt，复制粘贴剪切三个组合有单独规则 |
| 控制 Windows 时 Command+C | 转换为 Windows Ctrl+C，复制 |
| 控制 Windows 时 Command+V | 转换为 Windows Ctrl+V，粘贴 |
| 控制 Windows 时 Command+X | 转换为 Windows Ctrl+X，剪切 |
| 控制 Windows 时三指左滑 | 发送切换到右侧虚拟桌面的快捷键 |
| 控制 Windows 时三指右滑 | 发送切换到左侧虚拟桌面的快捷键 |

**用户长期偏好：以后配置任何 Windows 客户端，都统一使用 Option→Win、Command→Alt 的位置映射。** 新增设备仍需逐台配置，软件不会自动判断它是不是 Windows。

复制、粘贴、剪切规则目前作用于 **Mac 键盘经 Barrier 控制 Windows** 的场景，没有修改直接连接 Windows 的本机键盘。Windows 本机键盘的 Alt+C/V/X 若也要生效，需要另配 Windows 端规则。

## 二、完成情况

| 项目 | 已有证据 | 状态 |
| --- | --- | --- |
| Barrier 跨屏恢复 | 双向切换日志，用户确认“可以了” | 已确认恢复 |
| 两个已配置 Windows 的 Win/Alt 交换 | `zhangyuxi`、`zyx` 均有配置，服务确认重新加载 | 已配置，具体按键测试未单独确认 |
| 三指识别 | 底层读取器识别到三根手指 | 已确认识别 |
| 三指切换 Windows 桌面 | 用户反馈能触发但有明显延时；9 次按键发送，退出码 0 | 功能可触发，体验仍需验证 |
| 低延迟调整 | 阈值及按键间隔已修改，编译、重载成功 | 改善程度待用户确认 |
| Command+C/V/X → Ctrl+C/V/X | Karabiner 规则校验通过、配置加载、变量同步成功 | 实际复制、粘贴、剪切结果待确认 |
| Barrier 历史崩溃 | 检出同类事件队列崩溃报告 | 未证明已根治 |
| Mac 本地三指手势不受影响 | 脚本按屏幕状态放行 | 仍需实际确认 |

## 三、这次不能跨屏的真正原因

当时 Mac 与 Windows 已建立 TCP 连接，在线客户端实际名为 `zhangyuxi`，但 Mac 上边缘在配置中指向另一台未连接的 `zyx`。

将路径改为 **Mac ↑ `zhangyuxi`，`zhangyuxi` ↓ Mac** 并重新加载后，跨屏恢复。因此此次直接原因是屏幕连接关系错误。

同时发现 Barrier 2.4.0 在当前 macOS 上有历史崩溃记录。它是另一个稳定性问题，不能因为恢复跨屏就认为崩溃已经修复。

本次最终仍使用 Barrier，没有修改或替换其二进制。中途安装过 Deskflow 做迁移准备，按用户要求已停止迁移并退出，Windows 客户端没有更换。

详细证据和过程：[[Barrier-Mac控制Windows-排障修复与使用注意事项]]。

## 四、各个工具负责什么

| 工具                    | 职责                                                                          |
| --------------------- | --------------------------------------------------------------------------- |
| Barrier               | 连接两台电脑，转发鼠标与键盘，维护屏幕连接关系及 Win/Alt 映射                                         |
| Hammerspoon           | 判断当前控制哪台电脑，协调三指手势和 Windows 快捷键规则                                            |
| `trackpad-frames`     | 从 Mac 触控板底层读取真实接触点，解决高层接口只返回一根手指的问题                                         |
| `barrier-desktop-key` | 发送桌面切换所需的 Ctrl+Option+方向键，经 Barrier 的 Option→Win 交换后成为 Windows Ctrl+Win+方向键 |
| Karabiner-Elements    | 仅在 Windows 控制状态下，把 Mac Command+C/V/X 转为 Ctrl+C/V/X                          |

三指方案是识别手势后发送快捷键，不是 Windows 原生触控板协议，不提供原生的连续跟手动画。

## 五、当前配置位置

| 用途 | Mac 本地路径 |
| --- | --- |
| Barrier 生效配置 | `~/barrier-repaired.conf` |
| Barrier 日志 | `~/barrier-repair-20261114/barrier.log` |
| 原始配置及偏好备份 | `~/barrier-repair-20261114/` |
| Hammerspoon 入口 | `~/.hammerspoon/init.lua` |
| 手势和屏幕状态同步 | `~/barrier-gestures/barrier-gestures.lua` |
| 触控读取器源码及程序 | `~/barrier-gestures/trackpad-frames.c`、`trackpad-frames` |
| 桌面按键发送器源码及程序 | `~/barrier-gestures/barrier-desktop-key.c`、`barrier-desktop-key` |
| Karabiner 当前配置 | `~/.config/karabiner/karabiner.json` |
| 三个快捷键的独立规则文件 | `~/.config/karabiner/assets/complex_modifications/barrier_windows_clipboard.json` |
| Karabiner 修改前备份 | `~/barrier-gestures/karabiner.before-clipboard-shortcuts.json` |

Barrier 界面应选择“使用已有的配置”，指向 `barrier-repaired.conf`。不要把修改另一份文件或图形界面的交互布局当成已经修改当前外部配置。

## 六、重启电脑后检查

1. 启动 Mac 的 Barrier 服务端及 Windows 的 Barrier 客户端。
2. 确认客户端连接的是 Mac 当前局域网 IP；文档中的 IP 是排查时记录，不保证一直不变。
3. 确认 Mac 能向上进入 Windows、Windows 能向下返回。
4. 如需三指和统一快捷键，启动 Hammerspoon，确认“辅助功能”权限开启；本次没有设置 Hammerspoon 登录自动启动。
5. 菜单栏 `↔︎` 中手势开关应为 ON；开关现在会保存，重载后沿用状态。
6. Karabiner 服务需正常运行，并使用加入了规则的配置档 `Default profile`。
7. Windows 至少有两个虚拟桌面，才能观察左右切换。

若权限页面显示已经开启，但程序仍报告没有权限，先重启 Hammerspoon。本次确实遇到了这个情况，重启后权限与监听器才正常。

## 七、以后新增 Windows 的固定步骤

1. 记下客户端 Barrier 显示的真实屏幕名，包含大小写。
2. 在 `barrier-repaired.conf` 为它建立屏幕段及直接可达的往返路径。
3. 给这个 Windows 屏幕段加入：

```text
    实际Windows屏幕名:
        alt = super
        super = alt
```

4. 在 `barrier-gestures.lua` 的 `windows` 列表中加入该屏幕名，让手势和快捷键自动切换能识别它。
5. 修改前备份；重新加载后检查日志，再验证鼠标、按键、三指和返回 Mac 的操作。

屏幕名不要误用 Windows 用户名、IP 或旧电脑名。常用两台电脑直接相邻，避免路径依赖离线设备。

## 八、按现象快速排查

| 现象 | 优先检查 |
| --- | --- |
| 已连接但鼠标移不过去 | 实际屏幕名、连接方向、是否连到了离线电脑 |
| 没有连接 | 服务是否启动、当前 IP、TCP 24800、网络与防火墙 |
| 反复掉线 | 日志时间、系统崩溃报告、重复服务进程 |
| 三指完全无效 | Hammerspoon 权限、ON 开关、当前屏幕判断、底层读取器是否运行 |
| 三指识别但不切换 | Windows 是否有两个桌面、按键发送器退出码及错误输出 |
| 三指有延时 | 识别位移阈值、触控传递耗时、发送器耗时，再区分 Windows 动画时间 |
| Command+C/V/X 无效 | Karabiner 规则是否加载、Windows 状态变量同步、当前屏幕是否正确 |
| 返回 Mac 后快捷键异常 | `barrier_windows_shortcuts` 是否清零、Hammerspoon 是否异常退出 |

不要复用旧 PID。若要让 Barrier 重载配置，先查当前 `barriers` PID，再发送 `SIGHUP`，并检查日志中的 `reloaded configuration`。

## 九、三指延迟的当前参数

| 参数 | 原值 | 当前值 |
| --- | --- | --- |
| 水平位移触发阈值 | 触控板宽度 12% | 5% |
| 触控数据输出最小间隔 | 15 毫秒 | 5 毫秒，受设备实际帧率限制 |
| 每个按键事件间隔 | 15 毫秒 | 3 毫秒 |
| 六个按键事件总固定等待 | 约 90 毫秒 | 约 18 毫秒 |

一次手势只触发一次；水平位移需大于垂直位移 1.5 倍。已加入分段计时，后续应依据测量继续调整，不能把参数缩短等同于实际延迟已经解决。

详细过程：[[Barrier-三指切换Windows桌面-实验记录]]。

## 十、配置快照与恢复

本次最终整理的配置和源码快照保存在 [[assets/Barrier-20261114/增强功能/快照说明]]。

快照用于查看和恢复，不是当前程序自动读取的位置。以后改动生效配置后，快照不会自动更新。Hammerspoon 配置中包含本机绝对路径，换电脑时需调整。底层触控接口是系统私有接口，升级 macOS 后需要重新验证。

不要整份覆盖 Karabiner 用户配置来导入三个规则，避免覆盖已有的 Windows App 等映射。优先使用独立规则文件；完整恢复前先备份当前文件。

完整快捷键说明：[[Barrier-Windows快捷键统一映射]]。
