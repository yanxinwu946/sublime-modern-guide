# 脚本

都能直接跑，不依赖 pip，也不需要 Package Control 联网。

## sublime_default_apps.ps1

把 Sublime Text（含绿色/便携版）设为代码文件的默认打开方式。原理和实测数据见 [../docs/default-apps.md](../docs/default-apps.md)。

```powershell
.\sublime_default_apps.ps1                       # 自动探测 sublime_text.exe
.\sublime_default_apps.ps1 -Exe 'D:\SublimeText\sublime_text.exe'
.\sublime_default_apps.ps1 -DryRun                # 只看现状，不写注册表
.\sublime_default_apps.ps1 -Prompt                # 逐个弹窗收尾
.\sublime_default_apps.ps1 -Restore               # 按备份回退
```

输出里每个扩展名有四种状态：

| 状态 | 含义 |
|---|---|
| `OK` | 双击已进 Sublime，`Layer` 标注是靠 HKCU 还是补了 HKLM |
| `需手点` | `UserChoice` 被 UCPD 保护，写不进也删不掉 |
| `失败` | 系统停在"让用户自己选"，双击会弹选择框 |
| `现状` | `-DryRun` 时的只读探测结果 |

后两种用 `-Prompt` 走系统弹窗，选 Sublime 并勾「始终使用」。

关联写的是绝对路径，移动 Sublime 目录后需要重跑。首次运行会在脚本旁生成 `sublime-assoc-backup.json`，回退靠它。别用 `assoc` / `ftype` 验证，它们看不到 `UserChoice`。

## sort_tabs.py

解决"标签页太多没法整理"。放进 `Packages/User/` 后重启。

命令：

- `Sort Tabs Menu` — 弹出菜单选排序方式
- `Sort Tabs` — 带参数直接调用，`by` 可选 `name` / `extension` / `syntax` / `modified` / `created` / `activated` / `path`
- `Sort Tabs By Language` — 等价于按语言排序

只影响当前分组，不会跨分栏移动。

注意：`activated` 依赖插件运行期间记录的激活顺序，Sublime 刚启动时全是 0，用过一阵才准。

绑快捷键：

```json
[
  { "keys": ["ctrl+alt+s"], "command": "sort_tabs_menu" },
  { "keys": ["ctrl+alt+l"], "command": "sort_tabs_by_language" }
]
```

## extract_lines.py

解决"从一堆输出里挑出想要的行"。

命令：

- `Extract Lines` — 输入正则，再选模式
- `Extract Ips` — 内置 IPv4 正则的快捷入口

三个模式：

| 模式 | 行为 |
|---|---|
| 提取匹配行，去重并排序 | 最常用 |
| 提取匹配行，保留原始顺序 | 想看原文上下文时 |
| 删除匹配行，去重并排序 | 剔除噪声 |

逻辑：

- 有选区时只处理选区，没选区时处理整个文件（所以小心在大文件上执行）。
- 结果写到新的 scratch 视图，不改原文件。
- 去重按 `strip()` 后的内容判断，空行会被丢掉。

常用正则：

```regex
# IPv4
\b(?:\d{1,3}\.){3}\d{1,3}\b

# 域名
\b(?:[a-zA-Z0-9-]+\.)+[a-zA-Z]{2,}\b

# URL
https?://[^\s"'<>]+

# 含 error 的行
(?i)\berror\b

# 只留非空行
.+

# 端口
:\d{1,5}\b
```

在命令面板调用时可以带参数，省掉输入步骤：

```json
{
  "keys": ["ctrl+alt+i"],
  "command": "extract_ips"
}
```
