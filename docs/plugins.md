# 插件

按"解决什么问题"分类，只收维护活跃或用途明确的。装之前扫一眼插件主页的最近更新时间。

## 一、地基

| 插件 | 解决什么 |
|---|---|
| Package Control | 插件安装、升级、依赖解析，第一个装的就是它 |
| LSP | 给 Sublime 挂语言服务器，补全、跳转、重命名、诊断、代码操作都靠它 |
| SublimeLinter | 统一 lint 框架，配 eslint / flake8 / shellcheck 等 |
| BracketHighlighter | 括号、标签、引号、函数边界高亮 |

LSP 的正确用法是"装 LSP 本体 + 按语言单独装 server"，不要一次挂十个语言，启动会明显变慢。

## 二、写代码

| 插件 | 解决什么 |
|---|---|
| Emmet | `div.card>ul>li*3` 展开成 HTML |
| Terminus | 内嵌终端，不用来回切窗口 |
| GitSavvy | 完整 Git 操作：状态、提交、diff、分支、rebase |
| GitGutter | 行号槽显示新增/修改/删除 |
| SideBarEnhancements | 右键菜单补齐：复制路径、在浏览器打开、新建文件 |
| TodoReview | 汇总项目里的 TODO / FIXME |
| DocBlockr | 一键生成函数注释块 |
| AdvancedNewFile | 直接输入路径新建文件，自动建目录 |

GitSavvy 和 GitGutter 可以共存：前者管操作，后者管视觉提示。

## 三、标签页与文件（回应用户最初的"标签太多"）

| 插件 | 解决什么 |
|---|---|
| TabsExtra | 标签排序（按名称、路径、扩展名、语法、修改时间、创建时间、最近激活）、固定标签、批量关闭 |
| FileBrowser | 增强的文件浏览 |
| AutoFileName | 引用文件路径时自动补全 |
| SublimeFileBrowser | 侧边栏文件树，支持快捷键操作 |

原生 Sublime 能分栏（`Alt+Shift+2/3/4/5`），但**不会自动按语言或时间把标签分到不同栏**。想要这种效果只有两条路：TabsExtra 排序，或者自己写插件按 `view.syntax()` 把 view 移到对应 group。

## 四、文本处理

| 插件 | 解决什么 |
|---|---|
| Pretty JSON | JSON 格式化、压缩、校验 |
| AlignTab | 按分隔符对齐（`=`、`:`、`|` 都行） |
| Text Pastry | 批量编号、列编辑、序列生成 |
| RegReplace | 保存式正则替换，一条命令跑一串规则 |
| ConvertToUTF8 | 打开 GBK/GB18030 文件不乱码 |
| Unicode Character Highlighter | 高亮零宽字符、同形异码字符 |

最后两个在安全场景里很实用：文件里藏不可见字符一眼能看出来。

## 五、安全与资产处理

| 插件 | 解决什么 |
|---|---|
| [Xtools](https://github.com/chasingboy/Xtools) | IP / 域名 / URL / JS 路由提取，编码解码，扫描结果整理，外部命令调用 |
| Hex Viewer | 十六进制查看 |
| SublimeREPL | 在编辑器里跑交互式解释器 |

Xtools 的细节和常见坑见 [xtools.md](xtools.md)。仅用于授权测试。

## 六、主题

| 主题 | 特点 |
|---|---|
| Catppuccin | 低对比度、护眼，配色方案多 |
| One Dark | VS Code 同款，迁移成本最低 |
| Ayu | 明暗双版，界面干净 |
| Material Theme | 视觉冲击强，稍重 |

## 安装顺序建议

1. Package Control
2. LSP + 你实际用的语言 server
3. 按需加：Git、Emmet、标签管理
4. 主题最后装

插件不是越多越好。装完发现启动慢，用 `Package Settings → Package Control → Settings` 里的 `ignored_packages` 或者直接卸载不用的。
