# 离线安装

Sublime 的插件只有两种形态，落到两个目录：

```text
%APPDATA%\Sublime Text\Packages\            解压后的源码目录
%APPDATA%\Sublime Text\Installed Packages\  .sublime-package 打包文件
```

菜单里 `Preferences → Browse Packages` 直接打开的是第一个目录，上一级就是 `Installed Packages`。

## 方式一：源码目录（推荐，便于改）

1. 联网机器下载插件 ZIP。
2. 解压，**把目录名改成插件名**，例如 `Xtools`、`TabsExtra`。
3. 复制到 `Packages/`。
4. 重启 Sublime Text。
5. `` Ctrl+` `` 打开控制台，看有没有 `ImportError` / `ModuleNotFoundError`。

## 方式二：sublime-package

1. 拿到 `.sublime-package` 文件（本质是 zip）。
2. 放进 `Installed Packages/`。
3. 重启。

## 常见故障

**重启后插件没生效**
目录层级错了。不能是 `Packages/Xtools/Xtools/xtools.py`，必须直接是 `Packages/Xtools/xtools.py`。

**控制台报 ModuleNotFoundError**
插件依赖别的包。TabsExtra 这条链比较典型，需要 `mdpopups`、`python-markdown`、`pygments`、`markupsafe`、`python-jinja2`，都要按同样方式逐个放进 `Packages/`。

**同名冲突**
不要同时保留 `Packages/TabsExtra/` 和 `Installed Packages/TabsExtra.sublime-package`，会重复加载。

**中文用户名路径异常**
部分插件（含 Xtools）在路径含中文时出错，按插件 README 改源码里的 `HOME`，或换纯英文用户目录。

**zip 包名对不上**
Sublime 用目录名做插件标识，`.sublime-package` 的文件名同样要等于插件名。

## 懒人方案

如果只是为了解决"标签太多"，不想折腾依赖，直接用本仓库的 `scripts/sort_tabs.py`。它只用 `sublime` 和 `sublime_plugin`，丢进 `Packages/User/` 就能跑。

同理 `scripts/extract_lines.py` 只用标准库 `re`。

## 完全离线的一台机器

没有网络时 Package Control 也无法拉取索引。可行的顺序是：

1. 在联网机器装好全部插件。
2. 整目录打包 `%APPDATA%\Sublime Text`（或者至少 `Packages` + `Installed Packages`）。
3. 目标机器解压覆盖同名目录。
4. 启动后检查控制台。

注意不同机器的 Sublime 版本差异，跨大版本覆盖可能引入不兼容的 API 调用。
