# 设为默认打开方式

绿色/便携版也能做默认程序，关联存的是 exe 绝对路径，和安装版机制相同。但 2025 年之后的 Windows 上，改一条注册表这条路已经不通了。

实测环境：Windows 11 25H2（build 26200）、UCPD.sys 4.9.2、Sublime Text 4215，便携版在 `D:\SublimeText`。

## 为什么写不进去

**真正生效的键带签名。** Win8 之后，双击时优先级最高的是 `HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\FileExts\.ext\UserChoice`，它的 `Hash` 由 扩展名 + 用户 SID + ProgId + 写入时刻 + 一段固定字符串 算出。对不上，Windows 就当作没选过，每次双击都问一遍。`assoc` / `ftype` 改的是 `HKCR`，碰不到这里。

**25H2 换了算法。** 本机出现了配套的 `UserChoiceLatest` 键，哈希改为含机器码的新算法。拿旧算法（Firefox `WindowsUserChoice.cpp`、PS-SFTA / SetUserFTA 那一套）对着现成键反算，10 个里 10 个不匹配：

```text
.txt   AppX4ztfk9wxr86nxmzzq47px0nh0e58b8fw   存 3ByQumGM2DQ=   算 OuNDXZbgUXI=
.html  MSEdgeHTM                              存 LgXqW2eugGQ=   算 Aa+HDJa7Rf8=
.xlsx  Excel.Sheet.12                         存 FI2ZaTMqYgg=   算 ofuXvoGv74o=
```

伪造哈希等于把系统推进"每次双击都弹框"的坏状态，比不改还糟。

**UCPD 直接拦。** `UCPD.sys` 拒绝第三方进程碰受保护的 `UserChoice`：

```text
写 .txt UserChoice        → Requested registry access is not allowed
删 .txt UserChoice        → Access is denied
删 .txt UserChoiceLatest  → 成功
```

脚本层面写不进也删不掉，只能由用户在系统弹窗里点一次。

## 脚本怎么做

绕开 `UserChoice`，三层：

| 步骤 | 内容 | 需管理员 |
|---|---|---|
| 1 | 注册 `HKCU\Software\Classes\SublimeText.File`，并登记 `Applications\sublime_text.exe` 作为候选 | 否 |
| 2 | `.ext` 默认值指向该 ProgId：先 HKCU，被机器级空值压住时补 HKLM | 第 2 步要 |
| 3 | 删掉旧的 `UserChoice` / `UserChoiceLatest`，让上一步接管 | 否 |

没有用户选择时，Windows 回落到 `.ext` 的默认 ProgId，这条路径不涉及哈希。

69 个扩展名的结果：

| 状态 | 数量 | 例 |
|---|---|---|
| 已生效 | 55 | `.txt .js .ts .py .c .cpp .h .cs .xml .ps1` 等 |
| 需点一次 | 6 | `.log .ini .html .htm .svg .psm1`，UCPD 保护，现在还是记事本 / Edge |
| 需点一次 | 8 | `.cc .cxx .hpp .hxx .bat .asm .s .mk`，系统停在"让用户自己选" |

剩下这 14 个用 `-Prompt`：脚本逐个弹出系统「打开方式」框，选 Sublime Text 并勾「始终使用此应用」。系统弹窗写入走受信任进程，UCPD 放行，一次永久生效。

## 用法

```powershell
.\scripts\sublime_default_apps.ps1            # 自动探测 sublime_text.exe 并配置
.\scripts\sublime_default_apps.ps1 -Exe 'D:\SublimeText\sublime_text.exe'
.\scripts\sublime_default_apps.ps1 -DryRun    # 只看现状
.\scripts\sublime_default_apps.ps1 -Prompt    # 逐个弹窗收尾
.\scripts\sublime_default_apps.ps1 -Extensions .md -Prompt
.\scripts\sublime_default_apps.ps1 -Restore   # 按备份回退
```

验证别只看注册表，看系统解析结果——`AssocQueryString` 走的是和资源管理器同一套逻辑：

```powershell
Add-Type -TypeDefinition @'
using System; using System.Text; using System.Runtime.InteropServices;
public static class AP {
  [DllImport("shlwapi.dll", CharSet=CharSet.Unicode)]
  private static extern int AssocQueryStringW(int f,int s,string a,string e,StringBuilder b,ref int l);
  public static string Q(string a){int l=2048;var sb=new StringBuilder(l);
    int hr=AssocQueryStringW(0,1,a,null,sb,ref l);return hr==0?sb.ToString():"HR="+hr.ToString("X8");}
}
'@
[AP]::Q('.py')   # 应是 "D:\SublimeText\sublime_text.exe" "%1"
```

## 坑

- 关联里是绝对路径，**移动 Sublime 目录后重跑**。
- 装了会抢关联的软件（VSCode、WebStorm 等）之后会被抢回去，重跑即可。
- `.md` 默认没动，留给 Typora；要接管加 `-Extensions .md -Prompt`。
- 别用 `assoc` / `ftype` 验证，它们看不到 `UserChoice`，只会给你"已经改了"的假象。
- 便携版的配置在 `Data\`，换目录时连它一起搬。
- 想把 `subl` 加进 Path：把 Sublime 目录追加到用户 Path，之后 `subl .` 开工程。

## 参考

- Firefox `browser/components/shell/WindowsUserChoice.cpp` — 旧哈希的完整实现
- UCPD.sys 逆向分析（kolbicz blog）— 保护范围与拦截机制
- Microsoft Learn *Windows app defaults platform* — 官方明确不允许程序化修改默认应用
