# Barrier：Mac 控制 Windows 排障修复与使用注意事项

> 排查日期：2026-11-14。  
> 结果：修正跨屏连接关系后恢复控制，用户确认“可以了”。后续加入 Windows 统一按键映射。  
> 用户偏好：以后配置 Windows 客户端，一律使用 **Mac Option → Windows Win，Mac Command → Windows Alt**。

## 一、这次问题究竟出在哪里

**本次不能正常跨屏的直接原因，是配置连接到了错误的屏幕名。** 网络连接建立成功，并不代表鼠标一定能跨到目标电脑。

| 项目 | 本次检查结果 |
| --- | --- |
| Mac 角色 | 服务端，使用 Mac 的键盘和鼠标 |
| Mac 屏幕名 | `ZhangMacBook-Pro.local` |
| 在线 Windows 客户端名 | `zhangyuxi` |
| 另一台已配置的电脑 | `zyx`，本次检查时未连接 |
| 当时 Mac IP | `192.168.50.83` |
| 当时在线客户端 IP | `192.168.50.248` |
| 服务端端口 | TCP `24800` |
| Mac 软件 | Barrier `2.4.0-release` |
| Mac 系统 | macOS `26.6.2`，Intel Mac |

旧配置中，Mac 的上边缘连接的是 `zyx`，而真正在线的是 `zhangyuxi`。因此原本预期的“鼠标向上进入 Windows”路径没有接到在线电脑。

修复后常用路径为：

```text
Windows：zhangyuxi
        ↑ ↓
Mac：ZhangMacBook-Pro.local
```

- 鼠标从 Mac 上边缘移出 → 进入 Windows。
- 鼠标从 Windows 下边缘移出 → 返回 Mac。
- 旧电脑 `zyx` 的配置仍然保留，但常用两台电脑之间已有直接通路。

## 二、完整排查过程

### 1. 检查进程、偏好设置和配置文件

确认 Mac 正在运行 Barrier 图形界面及 `barriers` 服务端进程，监听 `24800` 端口。检查了偏好文件、原配置文件和进程实际加载的临时配置。

发现“设置中指向的文件”与当时“进程实际加载的临时配置”不一致，说明仅修改某一份文件，不一定会改变当前运行行为。原文件里为 `zyx` 设置的 Alt/Win 交换，也未出现在当时实际运行的配置中。

### 2. 检查崩溃记录

11 月 13 日至 14 日共发现 13 份 `barriers` 崩溃报告，其中 14 日 12 份。崩溃涉及 `OSXEventQueueBuffer::addEvent`、`PostEventToQueue` 等事件队列代码，多数由鼠标移动触发，异常为 `EXC_BAD_ACCESS / SIGSEGV`。

最初据此怀疑旧版软件与当前 macOS 的兼容问题，并考虑迁移 Deskflow。随后继续排查才定位到本次跨屏故障的配置错误。

**必须区分两个结论：**

- 屏幕连接关系配错：本次已经修复，并有双向切换日志及用户确认。
- Barrier 历史崩溃：确实存在，但本次没有修改源码、替换服务端二进制，也没有证明崩溃隐患已永久消除。

### 3. 检查网络与客户端身份

TCP 状态显示 Mac 与 `192.168.50.248` 已建立连接。重启后服务日志进一步确认：

```text
[2026-11-14T16:40:33] NOTE: client "zhangyuxi" has connected
```

因此无需先登录 Windows 改防火墙或重装客户端，应先检查服务端的屏幕名和连接方向。曾尝试通过 SSH 读取 Windows 主机名，但认证未通过；没有修改 Windows 系统或客户端。

### 4. 备份并干净重启 Barrier

备份了原偏好设置、原配置和实际运行的临时配置。退出后仍有旧进程存在，因此终止旧界面和服务进程，再重新启动 Barrier，避免残留会话。

同时进行了以下调整：

- 关闭文件拖拽功能，暂不使用这项附加功能；没有证据证明它就是历史崩溃根因。
- 将日志级别从 `DEBUG` 调为 `INFO`，开启文件日志。
- 将实际运行配置另存为固定文件，并明确选用“使用已有的配置”。

### 5. 修正屏幕连接关系并重新加载

将 Mac 的 `up` 目标由 `zyx` 改为 `zhangyuxi`，并为 `zhangyuxi` 加入返回 Mac 的 `down` 路径。使用服务端 `SIGHUP` 重新加载配置，日志确认：

```text
[2026-11-14T16:41:36] NOTE: reloaded configuration
```

### 6. 验证跨屏恢复

测试鼠标向上移出 Mac 后，日志记录：

```text
[2026-11-14T16:41:58] INFO: switch from "ZhangMacBook-Pro.local" to "zhangyuxi" at 1720,1439
[2026-11-14T16:42:13] INFO: switch from "zhangyuxi" to "ZhangMacBook-Pro.local" at 1342,8
```

后续还有多次双向切换记录，用户确认已经可以使用。日志中的 `cursor may not be visible` 警告本身不能单独作为连接失败的依据，应结合实际操作和切换记录判断。

### 7. 中途评估过的替代方案

曾下载、校验并安装 Deskflow `1.27.0`，准备兼容旧客户端的配置，但用户要求先只修 Barrier，因此停止迁移并退出 Deskflow。最终恢复使用的是 Barrier；Windows 端没有更换软件。Deskflow 应用及准备文件仍保留，未设为当前共享服务。

曾下载 Barrier 同版本源码用于定位问题，但未编译、修改或部署修补版。

## 三、以后所有 Windows 都使用的按键映射

用户明确要求：**以后只要是 Windows 电脑，都做下面这组映射。**

| Mac 实际按键 | Windows 收到的按键 | 验证方式 |
| --- | --- | --- |
| Option / ⌥ | Win | 单按 Option，应打开开始菜单 |
| Command / ⌘ | Alt | Command + Tab，应执行 Windows 的 Alt + Tab |

在 Barrier 配置的 `section: screens` 中，对每一个 Windows 屏幕名分别加入：

```text
    Windows的实际屏幕名:
        alt = super
        super = alt
```

其中 Barrier 的 `alt` 对应 Mac Option，`super` 对应 Mac Command / Windows Win。当前 `zhangyuxi` 和 `zyx` 都已配置这组交换，服务日志确认配置重新加载。

**新增 Windows 客户端不会自动继承这个设置。** 必须在该客户端自己的屏幕配置下加入两行，不要只改旧电脑，也不要将这组 Windows 专用交换加到 Mac 屏幕段。

原来 Mac 屏幕段中的 `shift = ctrl`、`ctrl = shift` 保持不变；若以后出现 Ctrl/Shift 快捷键问题，应单独检查这组原有设置。

Win/Alt 映射的配置加载已经确认；本次写入文档时，尚未收到用户对两个具体按键测试结果的确认。

## 四、当前生效的配置与日志

| 用途 | Mac 本地位置 |
| --- | --- |
| 当前使用的配置 | `/Users/zhangyuxi/barrier-repaired.conf` |
| 当前服务日志 | `/Users/zhangyuxi/barrier-repair-20261114/barrier.log` |
| 本次备份目录 | `/Users/zhangyuxi/barrier-repair-20261114/` |
| 原配置文件 | `/Users/zhangyuxi/barrier-mac-windows.conf`，不是本次最终选用文件 |
| Barrier 偏好设置 | `~/Library/Preferences/com.github.Barrier.plist` |
| 系统崩溃报告 | `~/Library/Logs/DiagnosticReports/barriers-*.ips` |

最终关键连接配置：

```text
section: links
    zhangyuxi:
        right = zyx
        down = ZhangMacBook-Pro.local
    zyx:
        left = zhangyuxi
        down = ZhangMacBook-Pro.local
    ZhangMacBook-Pro.local:
        up = zhangyuxi
end
```

文档附件保存的是本次修复快照，今后运行配置改变后，附件不会自动更新：

- [[assets/Barrier-20261114/修复前实际运行配置.conf|修复前实际运行配置]]
- [[assets/Barrier-20261114/修复后配置.conf|修复后配置（含两个 Windows 的按键映射）]]
- [[assets/Barrier-20261114/验证日志.log|本次验证日志]]

## 五、以后怎么避免再遇到

1. **屏幕名必须一致。** 服务端配置中的名称要与客户端 Barrier 显示的屏幕名完全一致，包含大小写；屏幕名不是 IP，也不一定等于 Windows 用户名。
2. **常用设备直接相连。** 不要让进入常用 Windows 的路径依赖一台经常关机的中间电脑。调整摆放、删除或改名设备后，检查往返两个方向。
3. **只维护明确的一份生效配置。** 当前使用“使用已有的配置”，路径为 `barrier-repaired.conf`。修改图形界面的交互布局不等于修改这份外部文件，避免混用两种配置方式。
4. **改完要重新加载并验证。** 看到 `reloaded configuration` 才说明服务读取了更新；再实际测试跨屏往返和快捷键。
5. **所有新增 Windows 都加入 Option/Win、Command/Alt 映射。** 先确认真实屏幕名，再把两行写到对应段落。
6. **IP 变化后检查连接地址。** 文中的 IP 是排查当时值；Windows 客户端应连接 Mac 当前局域网 IP。只有反复因 DHCP 改变地址而断连时，再考虑路由器地址保留。
7. **避免重复启动服务。** 正常 Mac 服务端应只有一个 `barriers` 实例。重启应用后若旧服务残留，先确认进程及端口占用，不要反复启动。
8. **保留 INFO 日志。** 日常不必一直开高等级调试。日志文件会增长，长期使用时注意大小，必要时先备份、停服务后归档旧日志。
9. **不要把这次恢复理解为历史崩溃已根治。** 若再次频繁掉线，按崩溃时间查新报告，单独处理稳定性问题。

## 六、下次出问题，按现象检查

| 现象 | 优先检查 |
| --- | --- |
| 已连接，但鼠标移不过去 | 在线客户端实际屏幕名、`section: links`、方向及是否经过离线电脑 |
| 完全没有连接 | Mac 服务是否启动、当前 IP、24800 端口、两端网络及防火墙 |
| 能跨屏，但快捷键颠倒 | 对应 Windows 屏幕段的 `alt/super` 映射、原有 Ctrl/Shift 映射 |
| 经常断开并重连 | 日志时间、`barriers` 崩溃报告、重复进程 |
| 普通窗口能控制，管理员窗口不行 | Windows 客户端运行权限、服务模式与 UAC；本次未验证该场景 |
| 鼠标正常，复制粘贴异常 | `clipboardSharing`、客户端状态和剪贴板相关日志 |

Mac 上常用的只读检查命令：

```bash
# 查看当前 Barrier 进程和实际启动参数
ps -axo pid,comm,args | rg '[b]arrier'

# 查看监听端口与已连接客户端
lsof -nP -a -c barriers -iTCP

# 查看最近日志
tail -n 60 /Users/zhangyuxi/barrier-repair-20261114/barrier.log

# 检查当前配置
cat /Users/zhangyuxi/barrier-repaired.conf

# 列出最近的崩溃报告
ls -t ~/Library/Logs/DiagnosticReports/barriers-*.ips | head
```

修改配置前先复制备份。需要重新加载时，先从进程列表确认**当前** `barriers` PID，再执行：

```bash
kill -HUP <当前barriers进程PID>
```

不要照抄本次会话里的 PID：进程重启后 PID 会变化。重新加载后，应在日志看到 `reloaded configuration`。

## 七、必要时回退

- 回退前先保存当前配置，避免丢失后续新增设备和映射。
- 备份 `running.conf` 是修复前实际配置；`before-win-alt-fix.conf` 是跨屏修复后、加入 Win/Alt 交换前的配置。
- 恢复旧文件可能同时恢复旧的错误跨屏路径，因此通常应只撤销有问题的局部设置。
- 本次原始偏好文件和原配置都保存在备份目录。若需要完全恢复，先退出 Barrier，再恢复偏好设置，并重新确认其实际加载的文件。

## 参考

- [Barrier 官方排障说明](https://github.com/debauchee/barrier/wiki/Troubleshooting)
- [Barrier 2.4.0 发布与维护状态](https://github.com/debauchee/barrier/releases)

本次根因判断以本机配置、连接状态、服务日志和实际使用反馈为依据，不能仅凭项目维护状态推定某一次故障原因。


## 后续增强功能与总览

- [[Mac与Windows键鼠共享-配置总览与维护指南]]：当前配置、状态、启动与维护入口。
- [[Barrier-三指切换Windows桌面-实验记录]]：三指识别修复与低延迟调整。
- [[Barrier-Windows快捷键统一映射]]：复制、粘贴、剪切的 Windows 专用规则。
