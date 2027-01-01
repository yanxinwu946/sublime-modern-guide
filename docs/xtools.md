# Xtools

仓库：<https://github.com/chasingboy/Xtools>（V4.2.3）

一个 Sublime Text 插件，同时是资产处理和命令行调用工具。作者做渗透测试时把重复劳动收进了编辑器，所以它的定位是"少按 Ctrl+C / Ctrl+V"。

## 能做什么

**IP / 域名 / URL**

- 提取 IPv4（内网、外网、IP 段）
- IPv4 与 C 段互转
- 地址范围拆分，支持 `1.1.1.1-100`、`1.1.1.1-1.1.1.100`、`1.1.1.1/24`、`1.1.1.1/28`
- 统计 IPv4 出现次数
- 提取根域名、子域名、带路径和不带路径的 URL
- 从 js / 文本里提取路由
- 过滤 CDN 和 DNS 域名、IP（字典需自行补充）

**文本处理**

- 删除特殊字符、空格、`[*]`、`(*)`
- 按行提取 / 按行删除指定内容
- 按字典替换 key 和 value
- 一键排序去重

**编码解码**

- base64 编解码
- URL 编解码
- MD5

**扫描结果整理**

- nmap / masscan XML 转 `host:port`
- fscan 结果按 `ip:port`、`web-poc`、`weak-password`、`web-info` 分类，弱口令单独归类，指纹标红
- httpx / nuclei 结果排序加高亮
- dirsx 结果分类

**调用外部命令**

- 通过配置项直接跑 curl、sqlmap、httpx、nuclei、dirscan 等
- 支持 Windows 命令行调用

**其他**

- 生成文件上传数据包
- 反弹 Shell 命令生成
- 内置 Palenight / Catppuccin 两套主题，专门优化扫描结果的显示

## 安装

1. 下载源码 ZIP，GitHub 下载下来叫 `Xtools-main.zip`。
2. 解压，**必须把目录重命名为 `Xtools`**，否则部分路径会出错。
3. `Preferences → Browse Packages` 打开插件目录，把 `Xtools` 目录放进去。
4. 重启 Sublime Text。

macOS 上 Python 调终端需要 `applescript` 模块，不要删。

## 配置命令行

`Xtools → Xtools Setting → Setting Config` 打开配置文件，在注释范围内添加：

```json
/* 通过 <args->cmd> 设置命令, 设置目标为 target.txt, 运行时自动替换为临时文件
   eg: httpx -l target.txt
*/
{
    "caption": "httpx",
    "command": "run_cmd",
    "args": {"cmd":"httpx -sc -title -l target.txt"}
},
{
    "caption": "nuclei",
    "command": "run_cmd",
    "args": {"cmd":"nuclei -l target.txt"}
},
{
    "caption": "sqlmap",
    "command": "run_cmd",
    "args": {"cmd":"sqlmap -r target.txt"}
},
/* -- END -- */
```

Windows 下命令不在 `PATH` 里时写绝对路径，注意 JSON 里反斜杠要转义：

```json
{
    "caption": "httpx",
    "command": "run_cmd",
    "args": {"cmd":"C:\\Users\\kali\\httpx\\httpx.exe -sc -title -l target.txt"}
}
```

`target.txt` 是占位符，运行时会替换成当前选中内容写出的临时文件。

## 常见故障

### 功能全是灰的

按顺序查：

1. 系统用户名是不是中文
2. 目录名是不是 `Xtools`
3. `applescript` 有没有解压
4. issues 里有没有同款问题

### 中文用户名导致安装失败

编辑 `xtools.py`，把 `HOME` 改成硬编码：

```python
HOME = os.path.expanduser("~")
#HOME = "C:\\Users\\" + u"<用户名>"   # windows
#HOME = "/Users/" + u"<用户名>"      # osx
#HOME = "/home/" + u"<用户名>"       # linux
workdir = os.path.join(HOME, '.xtools')
```

### 新版 Sublime 上功能失效

Sublime 4166~4199 的接口变过，`new_view` 里旧的 `insert` 会报错。修法是：

```python
def new_view(view, edit, text):
    new_view = view.window().new_file()
    new_view.set_scratch(True)
    # 旧版本 Sublime Text
    # new_view.insert(edit, 0, text.strip())
    # 新版本 Sublime Text
    new_view.run_command('insert', {'characters': text.strip()})
    view.window().focus_view(new_view)
```

`run_command('insert', ...)` 新旧版本都兼容，Xtools 最新版默认就用这个。

### 界面是英文

`Xtools → Xtools Setting → English 🔜 Chinese` 切换。

## 边界

Xtools 的功能天然指向渗透测试，只用在你**有授权**的目标上。未授权扫描、爆破、注入不属于"学习用途"。仓库里的配置示例（反弹 Shell、上传数据包）用于授权测试和防护验证。
