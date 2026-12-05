---
tags:
  - Barrier
  - macOS
  - Windows
  - 键盘
updated: 2026-11-17
---

# Barrier：Option 与 Command 映射 Windows 键位

## 目标与适用范围

Mac 作为 Barrier 服务端，用 Mac 键盘控制 Windows 时：

| 实体按键 | Windows 收到 | Mac 本机收到 |
| --- | --- | --- |
| Option ⌥ | Win | Option |
| Command ⌘ | Alt | Command |

只在 Barrier 的 **Windows 屏幕配置** 中交换 Alt / Super。无需修改 macOS「修饰键」或 Karabiner 的全局按键映射。

关联：[[Barrier-Windows快捷键统一映射]]、[[Barrier-Mac控制Windows-排障修复与使用注意事项]]。

## 推荐操作：在 Barrier 界面修改

1. 在 Mac 打开 Barrier，确认勾选「服务端 — 共享此电脑的鼠标和键盘」。
2. 确认当前选择「交互配置」，点击「设置服务端…」。
3. 在屏幕布局中，双击要控制的 **Windows 屏幕**，进入屏幕设置。
4. 找到修饰键映射，将 **Alt 设置为 Super**，将 **Super 设置为 Alt**。Super 就是 Windows 的 Win 键；Mac 的 Command 在 Barrier 中对应 Super，Option 对应 Alt。不要把 Meta 当成 Super。
5. 其他修饰键保持原设置，确认并返回。
6. 如果有多个 Windows 屏幕，逐一设置。本机当前两台 Windows 的屏幕名为 `zhangyuxi`、`zyx`，两者均已交换。
7. 保存服务端设置，点击主窗口「应用」。必要时停止后再开始 Barrier，等待 Windows 重新连接。

**不要修改 Mac 屏幕 `ZhangMacBook-Pro.local` 的 Option / Command 映射。** 本次也没有改动其中其他既有设置。

## 如果使用配置文件

只有主窗口选中「使用已有的配置」，并指向对应文件时，该文件才是生效来源。若选中「交互配置」，单独修改 `.conf` 文件不会改变当前内部配置。

在每个 Windows 屏幕下面加入：

```conf
section: screens
    zhangyuxi:
        alt = super
        super = alt
    zyx:
        alt = super
        super = alt
    ZhangMacBook-Pro.local:
        # 保留 Mac 屏幕原有设置
end
```

上面只示意需要修改的位置；不要用它覆盖完整配置，以免丢失屏幕布局、别名和其他选项。

修改后保存文件，再在 Barrier 中应用或停止后重新开始。

## 本次实际修改与验证记录

- 日期：2026-11-17。
- 生效方式：Barrier 的交互配置（内部配置）。
- 修改对象：Windows 屏幕 `zhangyuxi`、`zyx`。
- 修改内容：`alt = super`、`super = alt`。
- 已检查运行中的 Barrier 服务进程所读取的临时配置，两台 Windows 均包含交换规则；日志确认 `zhangyuxi` 重新连接。
- 未进行实体键盘的端到端按键测试，可按下一节自行验证。

相关文件：

| 用途 | 路径 |
| --- | --- |
| 内部配置持久化位置 | `~/Library/Preferences/com.github.Barrier.plist` |
| 修改前备份 | `~/barrier-modifier-backup-20261117/com.github.Barrier.plist` |
| 本次导出的配置副本 | `~/barrier-windows-modifiers.conf` |
| 原有配置文件 | `~/barrier-repaired.conf` |
| Barrier 日志 | `~/barrier-repair-20261114/barrier.log` |

导出的配置副本可供参考；当前使用的仍是交互配置。不要直接编辑运行时 `/private/var/folders/.../T/Barrier.*` 临时文件作为长期设置，它会重新生成。

## 自行验证

1. 将鼠标移到 Windows，单按 Option 再松开，应打开开始菜单。
2. 在 Windows 按 Command+Tab，应执行 Alt+Tab 切换窗口。
3. 将鼠标移回 Mac，Command+Tab 应正常切换 Mac 应用；Option 保留 Mac 原有功能。
4. 若无效，先检查当前使用的是「交互配置」还是「使用已有的配置」，再确认修改的是鼠标所在的 Windows 屏幕，并重新应用设置。

### 复制粘贴的既有例外

本机另有只在 Windows 屏幕生效的 Command+C/V/X → Ctrl+C/V/X 规则，详情见 [[Barrier-Windows快捷键统一映射]]。本次保留该规则，所以这三个组合仍用于 Windows 复制、粘贴、剪切，不能用它们判断 Command 是否映射到 Alt。

## 恢复默认映射

在相同的 Windows 屏幕设置中，将 Alt 改回 Alt、Super 改回 Super，保存并应用。

如果使用配置文件，删除相应 Windows 屏幕下的 `alt = super`、`super = alt` 两行，再重新应用。

恢复后，Windows 上 Option → Alt、Command → Win；Mac 本机键位仍保持原样。日常回退优先使用界面修改，避免恢复整份旧备份时覆盖后来新增的配置。
