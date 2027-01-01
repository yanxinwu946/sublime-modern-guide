# 快捷键

Windows / Linux 为主，macOS 在括号里标注。Sublime 的默认键位在 `Preferences → Key Bindings` 里可查可改。

## 命令与导航

| 功能 | 键位 | 说明 |
|---|---|---|
| 命令面板 | `Ctrl+Shift+P`（`Cmd+Shift+P`） | 几乎所有功能都从这里进 |
| 快速打开文件 | `Ctrl+P`（`Cmd+P`） | 支持 `@` 跳符号、`#` 搜内容、`:` 跳行号 |
| 跳转到指定行 | `Ctrl+G`（`Cmd+G`） | 冒号形式也可，如 `120:8` |
| 跳转到符号 | `Ctrl+R`（`Cmd+R`） | 按当前文件的方法/类名 |
| 项目内搜索 | `Ctrl+Shift+F`（`Cmd+Shift+F`） | 支持正则、区分大小写、按文件过滤 |
| 打开控制台 | `` Ctrl+` ``（`` Ctrl+` ``） | 插件报错第一现场 |
| 侧边栏开关 | `Ctrl+K, Ctrl+B`（`Cmd+K, Cmd+B`） | 组合键，先按前者再按后者 |

## 多光标与选择

| 功能 | 键位 | 说明 |
|---|---|---|
| 选中当前词的全部出现 | `Alt+F3`（`Ctrl+Cmd+G`） | 官方 Find All，一次选中全文所有相同词 |
| 逐个添加下一个匹配 | `Ctrl+D`（`Cmd+D`） | 最常用的多选入口 |
| 跳过当前匹配 | `Ctrl+K, Ctrl+D`（`Cmd+K, Cmd+D`） | 遇到不想改的那一处 |
| 撤销最近一次选择 | `Ctrl+U`（`Cmd+U`） | 逐步回退多选，不撤销文字编辑 |
| 拆成多行光标 | `Ctrl+Shift+L`（`Cmd+Shift+L`） | 先选中多行，再拆 |
| 列选择 / 矩形选择 | `Ctrl+Shift+右键拖动`（`Option+拖动`） | 或 `Ctrl+Alt+↑/↓` 加光标 |
| 鼠标加光标 | `Ctrl+左键`（`Cmd+左键`） | 任意位置加光标 |
| 扩展选区 | `Ctrl+Shift+A`（`Cmd+Shift+A`） | 逐步扩大：词 → 引号内 → 括号内 → 整行 → 整块 |
| 收缩选区 | `Ctrl+Shift+Alt+A`（`Cmd+Shift+Alt+A`） | 与上一条相反 |
| 选中整行 | `Ctrl+L`（`Cmd+L`） | 连按可扩展 |
| 退出多选 | `Esc` | 回到单光标 |

### 最容易记错的一条

`Ctrl+Shift+A` **不是**"高亮所有相同词"。它执行 `expand_selection`，是往外扩选区。

要一次性选中当前词的全部出现：

```text
Alt+F3
```

要一个一个往下加：

```text
Ctrl+D
```

官方文档：

- 多选操作：<https://www.sublimetext.com/docs/multiple_selection_with_the_keyboard.html>
- 键位绑定：<https://www.sublimetext.com/docs/key_bindings.html>

## 编辑

| 功能 | 键位 |
|---|---|
| 复制当前行 | `Ctrl+Shift+D` |
| 删除当前行 | `Ctrl+Shift+K` |
| 上移 / 下移行 | `Ctrl+Shift+↑/↓` |
| 合并下一行 | `Ctrl+J` |
| 缩进 / 取消缩进 | `Tab` / `Shift+Tab` |
| 行注释 | `Ctrl+/` |
| 块注释 | `Ctrl+Shift+/` |
| 撤销 / 重做 | `Ctrl+Z` / `Ctrl+Y`（macOS 为 `Cmd+Shift+Z`） |
| 自动补全 | `Ctrl+Space` |
| 重命名符号（需 LSP） | `F2` |

## 标签与分栏

| 功能 | 键位 |
|---|---|
| 关闭当前标签 | `Ctrl+W` |
| 重新打开刚关闭的标签 | `Ctrl+Shift+T` |
| 下一个 / 上一个标签 | `Ctrl+Tab` / `Ctrl+Shift+Tab` |
| 两列 | `Alt+Shift+2` |
| 三列 | `Alt+Shift+3` |
| 两行 | `Alt+Shift+4` |
| 网格 | `Alt+Shift+5` |
| 单列 | `Alt+Shift+1` |
| 在分组间移动文件 | `Ctrl+Shift+1..4` |
| 聚焦左 / 右分组 | `Ctrl+Alt+←/→` |

`Alt+Shift+数字` 在部分 Windows 输入法或显卡驱动下会被占用，可在键位文件里改。

## 自定义键位

`Preferences → Key Bindings` 编辑的就是 `Packages/User/Default (Windows).sublime-keymap`。

```json
[
  {
    "keys": ["ctrl+alt+s"],
    "command": "sort_tabs_menu"
  },
  {
    "keys": ["ctrl+alt+e"],
    "command": "extract_lines",
    "args": { "pattern": "\\b\\d{1,3}(?:\\.\\d{1,3}){3}\\b" }
  }
]
```

写自定义键位的几条经验：

- 加 `context`，避免在输入框、终端、命令面板里误触发：

```json
{
  "keys": ["ctrl+alt+s"],
  "command": "sort_tabs_menu",
  "context": [{ "key": "num_selections", "operator": "equal", "operand": 1 }]
}
```

- 不要覆盖 `Ctrl+W`、`Ctrl+S`、`Ctrl+Z`、`Ctrl+F` 这类肌肉记忆键位。
- 平台差异用不同文件：`Default (Windows).sublime-keymap`、`Default (Linux).sublime-keymap`、`Default (OSX).sublime-keymap`。
- 改完保存即生效，不需要重启。
