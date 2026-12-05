# Barrier：Windows 复制、粘贴、剪切快捷键与 Mac 统一

> 配置日期：2026-11-14。适用范围：Mac 键盘通过 Barrier 控制 Windows。  
> 规则已加载、Karabiner 校验通过，尚待实际选中文字验证。

关联：[[Barrier-Mac控制Windows-排障修复与使用注意事项]]、[[Barrier-三指切换Windows桌面-实验记录]]。

## 使用方式

| Mac 键盘输入 | Windows 收到 | 功能 |
| --- | --- | --- |
| Command+C | Ctrl+C | 复制 |
| Command+V | Ctrl+V | 粘贴 |
| Command+X | Ctrl+X | 剪切 |

现有 Barrier 位置映射仍为 Option→Win、Command→Alt。上述三个组合在进入 Barrier 前由 Karabiner 单独转换，所以它们执行 Windows 的 Ctrl 快捷键；其他 Command 组合仍按照原设置作为 Windows Alt 组合使用。Ctrl+C/V/X 原有功能保留，未增加其他快捷键或带 Shift 的变体。

## 实现

- 在 Karabiner 当前选中的 `Default profile` 中加入三个组合键规则。
- 规则只在变量 `barrier_windows_shortcuts=1` 时生效。
- Hammerspoon 根据 Barrier 日志中的当前屏幕自动设置变量：`zhangyuxi`、`zyx` 为 1，Mac 或状态不可用时为 0。
- Hammerspoon 正常退出或重载时将变量清零。
- Mac 本地 Command+C/V/X 保持原行为。该功能依赖 Hammerspoon 和 Karabiner 正常运行。

## 文件与备份

| 用途 | 位置 |
| --- | --- |
| 生效规则 | `~/.config/karabiner/karabiner.json` |
| 可导入规则文件 | `~/.config/karabiner/assets/complex_modifications/barrier_windows_clipboard.json` |
| 修改前完整备份 | `~/barrier-gestures/karabiner.before-clipboard-shortcuts.json` |
| 屏幕状态同步 | `~/barrier-gestures/barrier-gestures.lua` |
| 修改前同步脚本 | `~/barrier-gestures/barrier-gestures.before-clipboard-shortcuts.lua` |

Karabiner 日志已确认重新读取配置；规则 lint 结果为 `ok`。系统扩展显示虚拟键盘驱动 `[activated enabled]`，连接设备列表中也有 Karabiner 虚拟键盘。Hammerspoon 的变量同步退出码为 0。

## 验证与排查

1. 将鼠标移到 Windows，在记事本中使用一段临时文字测试 Command+C/V/X。
2. 将鼠标移回 Mac，验证 Mac 自己的复制、粘贴、剪切仍正常。
3. 若 Windows 无效，检查 Hammerspoon 的当前屏幕、变量同步退出码，以及 Karabiner 是否正在使用 `Default profile`。
4. 若新增 Windows 客户端，除了 Barrier 的 Win/Alt 映射，也要把客户端实际屏幕名加入 Hammerspoon 的 Windows 列表。
5. 若退出 Hammerspoon 后 Mac 快捷键异常，检查并将 `barrier_windows_shortcuts` 清零。

此配置没有修改 Windows 本机键盘。因此使用直接插在 Windows 上的键盘按 Alt+C/V/X，并不会自动得到这些别名；该场景需要另行在 Windows 端配置。

## 回退

在 Karabiner 中移除规则 `Barrier Windows: Command+C/V/X to Control+C/V/X`，并清零上述变量即可停用。恢复完整备份前先保存当前配置，避免覆盖后续新增规则。
