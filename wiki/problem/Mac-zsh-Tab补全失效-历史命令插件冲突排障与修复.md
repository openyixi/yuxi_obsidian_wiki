# Mac zsh：同时保留上下键历史搜索和连续 Tab 路径补全

> 最终更新：2026-11-17。参考右侧 SSH 会话 `192.168.50.248` 的 Windows PowerShell 实际配置。  
> Mac 配置文件：`~/.zshrc`；补全插件：Oh My Zsh + zsh-autocomplete；保留 zsh-syntax-highlighting。

## 使用效果

| 输入与按键 | 行为 |
| --- | --- |
| 输入 `cd` | 下方显示以 `cd` 开头的历史输入，最多 10 条 |
| 输入 `cd` 后连续按 ↑ | 从最新开始，浏览更早的匹配历史 |
| 再按 ↓ | 返回较新的匹配历史 |
| 输入 `cd `（有空格）后按 Tab | 列出路径候选并插入第一个候选 |
| 继续按 Tab | 切换下一个路径候选，多个 Tab 可以循环 |
| 输入 `cd Dow` 后按 Tab | 根据当前目录前缀补全路径 |

历史搜索是修改当前输入行，不会自动执行命令；检查内容后按 Enter 执行。

## Windows 参考配置

读取右侧实际 PowerShell 的 `$PROFILE` 和 `Get-PSReadLineKeyHandler`，确认关键设置如下：

```powershell
Set-PSReadLineOption -EditMode Emacs -PredictionSource History -PredictionViewStyle ListView
Set-PSReadLineKeyHandler -Key Tab -Function MenuComplete
Set-PSReadLineKeyHandler -Key UpArrow -Function HistorySearchBackward
Set-PSReadLineKeyHandler -Key DownArrow -Function HistorySearchForward
```

远端配置文件：`C:\Users\zyx\Documents\PowerShell\Microsoft.PowerShell_profile.ps1`。

## 问题原因和修正过程

最初配置将 zsh-autocomplete 默认上下文设为历史搜索，并在 `line-pre-redraw` 中强制触发历史补全。结果 Tab 也沿用历史候选，而且出现 `completion cannot be used recursively (yet)`。

首次修复删除重绘钩子，并让 Tab 独立补全，但方向键仍然使用 `menu-select`，依赖历史列表已经生成，用户反馈上下选择失效。第二版改用插件的历史菜单，可以进入菜单，但操作语义仍不符合 PowerShell，且没有完整覆盖连续 Tab 切换。

最终方案按 Windows 实际配置分别处理三个功能：

1. 输入、空格、退格、粘贴之后同步显示前缀匹配的历史提示。避免在重绘钩子内部触发补全；关闭插件异步预测，避免覆盖当前候选。
2. 上下键直接使用 zsh 的 `history-beginning-search-backward/forward`，保持最初的输入前缀进行历史搜索。
3. Tab 使用独立的 `menu-complete` 上下文，并明确设置菜单插入行为，允许连续 Tab 切换路径。

注意：不要给上下键再套一层会改变历史搜索连续性判断的自定义 wrapper。最终版本直接绑定 zsh 内建历史搜索 widget。

## 下次手动修复

### 1. 备份并检查

```zsh
cp -p ~/.zshrc ~/.zshrc.backup-$(date +%Y%m%d-%H%M%S)
grep -nE 'codex-history|history_redraw|line-pre-redraw|default-context|bindkey|codex-command' ~/.zshrc
nano ~/.zshrc
```

删除旧的自定义历史刷新段：从注释 `# Refresh history synchronously when input changes; avoid missed async callbacks.` 到 `add-zle-hook-widget line-pre-redraw _codex_history_redraw`，包括该行。

删除旧的 `codex-history-select`、旧 Tab widget、旧方向键绑定，避免重复注册。不要删除其他插件自身的重绘钩子。

### 2. 写入最终配置

以下内容放在插件加载和其他按键配置之后。本机通过 `BEGIN/END CODEX POWERSHELL STYLE COMPLETION` 注释标记这段，后续更新应替换整段，避免重复追加。

```zsh
# BEGIN CODEX POWERSHELL STYLE COMPLETION
# Show history predictions while typing; arrows search the original input prefix.
zstyle ':autocomplete:*' default-context history-incremental-search-backward
# Predictions are refreshed by edit widgets below, without asynchronous races.
zstyle ':autocomplete:*' ignored-input '*'
setopt HIST_FIND_NO_DUPS

# Render history predictions after editing, outside line-pre-redraw to avoid
# recursively invoking completion from syntax-highlighting/redraw hooks.
_codex_history_predictions() {
  local curcontext=history-incremental-search-backward:::
  local -aU matches=( "${(@f)$(fc -lnm "${(b)BUFFER}*" -1 1 2>/dev/null)}" )
  matches=( "${(@)matches[1,10]}" )
  [[ -n $matches[1] ]] && compadd -U -Q -V history -a matches
  compstate[insert]=
  compstate[pattern_insert]=
  compstate[list]=list
}
zle -C codex-history-predictions list-choices _codex_history_predictions
_codex_insert_and_predict() {
  zle .self-insert
  (( PENDING || KEYS_QUEUED_COUNT )) && return 0
  [[ -n $BUFFER && $BUFFER != *$'\n'* ]] && zle codex-history-predictions
  return 0
}
zle -N self-insert _codex_insert_and_predict

# Keep predictions current after spaces, Backspace and terminal paste as well.
_codex_edit_and_predict() {
  zle ".$WIDGET" -- "$@"
  (( PENDING || KEYS_QUEUED_COUNT )) && return 0
  [[ -n $BUFFER && $BUFFER != *$'\n'* ]] && zle codex-history-predictions
  return 0
}
for _codex_edit_widget in magic-space backward-delete-char bracketed-paste; do
  zle -N "$_codex_edit_widget" _codex_edit_and_predict
done
unset _codex_edit_widget

# A separate completion context prevents history predictions from hijacking Tab.
# menu-complete inserts the first candidate and cycles on repeated Tab presses.
_codex_command_matches() {
  local curcontext=menu-complete:::
  local -a comppostfuncs=( _codex_command_post "$comppostfuncs[@]" )
  compstate[old_list]=
  autocomplete:_main_complete:new
}
_codex_command_post() {
  compstate[insert]=menu:1
}
zle -C codex-command-complete menu-complete _codex_command_matches
for _codex_keymap in emacs viins; do
  bindkey -M "$_codex_keymap" '^[[A' history-beginning-search-backward
  bindkey -M "$_codex_keymap" '^[OA' history-beginning-search-backward
  bindkey -M "$_codex_keymap" '^[[B' history-beginning-search-forward
  bindkey -M "$_codex_keymap" '^[OB' history-beginning-search-forward
  bindkey -M "$_codex_keymap" '^I' codex-command-complete
done
unset _codex_keymap
# END CODEX POWERSHELL STYLE COMPLETION
```

这段依赖现有 zsh-autocomplete 提供的 `autocomplete:_main_complete:new`。更换或卸载补全插件后需要相应调整。输入编辑 wrapper 调用 zsh 内建编辑 widget，不应在同一 shell 中反复 source 整份配置。

本机插件加载顺序：

```zsh
source "$ZSH/custom/plugins/zsh-autocomplete/zsh-autocomplete.plugin.zsh"
plugins=(git)
source "$ZSH/oh-my-zsh.sh"
```

### 3. 启动新 shell

```zsh
zsh -n ~/.zshrc
exec zsh
```

语法检查无输出即通过。也可以直接新开终端标签页。不要只用 `source ~/.zshrc` 判断结果：旧函数和旧钩子可能仍在，重复包装编辑 widget 也可能引入冲突。替换 shell 前先处理后台任务。

### 4. 检查绑定

```zsh
bindkey -M emacs '^I'
bindkey -M emacs '^[[A'
bindkey -M emacs '^[[B'
```

预期分别为：`codex-command-complete`、`history-beginning-search-backward`、`history-beginning-search-forward`。本机同时绑定 `viins` 和两种常见方向键转义序列。

## 验证方法

创建两个测试目录并进入：

```zsh
mkdir -p /tmp/zsh-tab-check/alpha_dir /tmp/zsh-tab-check/beta_dir
cd /tmp/zsh-tab-check
```

然后逐项手动测试：

1. 输入 `cd `，按一次 Tab，应出现目录列表并选中一个目录。
2. 再按 Tab，应切换到另一个目录；继续按 Tab 应循环。
3. 按 Ctrl+C 取消输入，输入 `cd alp` 再按 Tab，应补全为 `cd alpha_dir/`。
4. 按 Ctrl+C，输入 `cd`，下方应出现匹配的历史列表。
5. 连续按 ↑，应能浏览不同的历史 `cd` 命令；按 ↓ 应返回较新的匹配。
6. 刚完成 Tab 补全后，清空输入再搜索历史，仍应正常。
7. 不应出现 `completion cannot be used recursively` 错误。

本次通过交互式伪终端验证了命令补全、目录前缀补全、多次 Tab 切换和循环、连续历史后退/前进、Tab 后再搜历史以及输入时自动历史提示。

## 备份与回滚

相关备份：

- `~/.zshrc.backup-before-tab-fix-20261117`：最初修复前，Tab 已有问题。
- `~/.zshrc.backup-before-history-fix-20261117`：第一次修复后，上下选择仍有问题。
- `~/.zshrc.backup-before-powershell-style-20261117`：调整为 PowerShell 操作方式之前。

这些是排障阶段快照，不代表全部功能正常。若需要回滚，先保存当前配置，再按所需阶段恢复，例如：

```zsh
cp -p ~/.zshrc ~/.zshrc.before-rollback-$(date +%Y%m%d-%H%M%S)
cp -p ~/.zshrc.backup-before-powershell-style-20261117 ~/.zshrc
zsh -n ~/.zshrc
exec zsh
```
