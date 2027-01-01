#Requires -Version 5.1
<#
.SYNOPSIS
    把 Sublime Text（含绿色/便携版）设为各类代码文件的默认打开方式。
    实测环境：Windows 11 25H2 (build 26200) + UCPD.sys 4.9.2 + Sublime Text 4215。

.DESCRIPTION
    为什么不直接改注册表：
      1. Win8 起，双击文件真正生效的是
         HKCU\...\Explorer\FileExts\.ext\UserChoice，它带哈希签名；
      2. 25H2 起哈希换成了新算法（伴随 UserChoiceLatest 键，内嵌机器码）。
         用 Firefox / SetUserFTA 那套旧 MD5 算法在本机对着现成键反算，0/10 匹配，
         所以伪造 UserChoice 只会得到"每次双击都弹选择框"的坏状态；
      3. 2024 年起的 UCPD.sys 会直接拒绝第三方进程写/删受保护的 UserChoice，
         实测写 .txt 返回 "Requested registry access is not allowed"。

    因此本脚本绕开 UserChoice，走三层降级：
      第 1 层 注册 ProgId：HKCU\Software\Classes\<ProgId>（不需要管理员，永远可写）
      第 2 层 把 .ext 的默认值指向该 ProgId：先 HKCU 层，仍不生效再补 HKLM 层
      第 3 层 删掉旧的 UserChoice / UserChoiceLatest，让第 2 层接管
              被 UCPD 保护的扩展名删不掉，会落进"需手点"清单

    对"需手点"的那些用 -Prompt 逐个弹系统「打开方式」框：
    系统弹窗里的选择由受信任进程写入，UCPD 放行，勾一次「始终使用」永久生效。

.PARAMETER Exe
    sublime_text.exe 路径。不给则自动探测（注册表 App Paths、常见安装目录、便携版常见位置）。

.PARAMETER Extensions
    要处理的扩展名，默认覆盖常见代码/配置/文本文件。

.PARAMETER Restore
    按 sublime-assoc-backup.json 还原所有改动。

.PARAMETER DryRun
    只探测现状，不写注册表。

.PARAMETER NoMachine
    不写 HKLM 层（不想让改动对全机器所有用户生效时用）。

.PARAMETER Prompt
    对未生效的扩展名逐个弹出系统「打开方式」对话框，引导勾一次「始终使用」。

.EXAMPLE
    .\sublime_default_apps.ps1
    .\sublime_default_apps.ps1 -DryRun
    .\sublime_default_apps.ps1 -Prompt
    .\sublime_default_apps.ps1 -Extensions .md,.txt -Prompt
    .\sublime_default_apps.ps1 -Restore
#>
[CmdletBinding()]
param(
  [string]$Exe,
  [string[]]$Extensions,
  [switch]$Restore,
  [switch]$DryRun,
  [switch]$NoMachine,
  [switch]$Prompt
)

$ErrorActionPreference = 'Stop'
$ProgId = 'SublimeText.File'
$BackupFile = Join-Path $PSScriptRoot 'sublime-assoc-backup.json'
$FileExts = 'Software\Microsoft\Windows\CurrentVersion\Explorer\FileExts'

if (-not $Extensions) {
  $Extensions = @(
    '.txt', '.log', '.ini', '.cfg', '.conf', '.toml', '.properties', '.env',
    '.py', '.pyw', '.js', '.mjs', '.cjs', '.jsx', '.ts', '.tsx', '.vue',
    '.json', '.jsonc', '.json5', '.html', '.htm', '.css', '.scss', '.sass', '.less',
    '.xml', '.svg', '.c', '.h', '.cpp', '.cc', '.cxx', '.hpp', '.hxx', '.cs',
    '.java', '.kt', '.kts', '.go', '.rs', '.rb', '.php', '.pl', '.lua', '.swift',
    '.dart', '.scala', '.jl', '.r', '.sh', '.bash', '.zsh', '.ps1', '.psm1',
    '.bat', '.cmd', '.sql', '.tex', '.asm', '.s', '.v', '.sv', '.vh', '.vhd',
    '.gradle', '.cmake', '.mk', '.pro'
  ) | Select-Object -Unique
}

Add-Type -TypeDefinition @'
using System;
using System.Text;
using System.Runtime.InteropServices;

public static class AssocProbe
{
    [DllImport("shlwapi.dll", CharSet = CharSet.Unicode, SetLastError = false)]
    private static extern int AssocQueryStringW(int flags, int str, string assoc, string extra, StringBuilder outBuf, ref int outLen);

    // 返回当前用户双击该扩展名时真正会执行的命令行（会考虑 UserChoice）
    public static string Exe(string assoc)
    {
        int len = 2048; var sb = new StringBuilder(len);
        int hr = AssocQueryStringW(0, 1, assoc, null, sb, ref len);
        return hr == 0 ? sb.ToString() : "HR=" + hr.ToString("X8");
    }
}
'@

$HIVES = @{ HKCU = [Microsoft.Win32.Registry]::CurrentUser; HKLM = [Microsoft.Win32.Registry]::LocalMachine }
$IsAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)

function Get-Val([string]$Hive, [string]$SubKey, [string]$Name) {
  $k = $HIVES[$Hive].OpenSubKey($SubKey)
  if (-not $k) { return $null }
  try { return $k.GetValue($Name, $null) } finally { $k.Close() }
}
function Set-Val([string]$Hive, [string]$SubKey, [string]$Name, $Value) {
  $k = $HIVES[$Hive].CreateSubKey($SubKey, $true)
  try { $k.SetValue($Name, $Value, [Microsoft.Win32.RegistryValueKind]::String) } finally { $k.Close() }
}
function Del-Key([string]$Hive, [string]$SubKey) {
  $k = $HIVES[$Hive].OpenSubKey($SubKey, $true)
  if (-not $k) { return $false }
  $k.Close()
  $HIVES[$Hive].DeleteSubKeyTree($SubKey, $false)
  return $true
}
function Test-UcpdDenied($ErrorRecord) {
  $m = "$ErrorRecord " + $ErrorRecord.Exception.GetType().FullName + " " + $ErrorRecord.Exception.Message
  if ($ErrorRecord.Exception.InnerException) { $m += " " + $ErrorRecord.Exception.InnerException.Message }
  return $m -match 'not allowed|denied|拒绝'
}

function Find-Sublime {
  # 1. 脚本本身放在 Sublime 目录下的便携用法
  $local = Join-Path $PSScriptRoot 'sublime_text.exe'
  if (Test-Path -LiteralPath $local) { return $local }
  # 2. 注册表 App Paths
  foreach ($hive in @('HKCU', 'HKLM')) {
    $v = Get-Val $hive 'Software\Microsoft\Windows\CurrentVersion\App Paths\sublime_text.exe' ''
    if ($v -and (Test-Path -LiteralPath $v)) { return $v }
  }
  # 3. 常见目录（含便携版常放的盘根目录）
  $candidates = @(
    "$env:ProgramFiles\Sublime Text\sublime_text.exe",
    "${env:ProgramFiles(x86)}\Sublime Text\sublime_text.exe",
    "$env:LOCALAPPDATA\Programs\Sublime Text\sublime_text.exe",
    'D:\SublimeText\sublime_text.exe', 'C:\SublimeText\sublime_text.exe',
    'D:\Sublime Text\sublime_text.exe', 'E:\SublimeText\sublime_text.exe'
  )
  foreach ($c in $candidates) { if (Test-Path -LiteralPath $c) { return $c } }
  # 4. 各盘根目录下的 Sublime* 便携目录
  foreach ($d in (Get-PSDrive -PSProvider FileSystem).Root) {
    Get-ChildItem -LiteralPath $d -Directory -Filter 'Sublime*' -ErrorAction SilentlyContinue | ForEach-Object {
      $p = Join-Path $_.FullName 'sublime_text.exe'
      if (Test-Path -LiteralPath $p) { return $p }
    }
  }
  return $null
}

# ================= 还原 =================
if ($Restore) {
  if (-not (Test-Path -LiteralPath $BackupFile)) { throw "找不到备份：$BackupFile" }
  $bak = Get-Content -LiteralPath $BackupFile -Raw | ConvertFrom-Json
  foreach ($r in $bak.Extensions) {
    foreach ($pair in @(@('HKCU', $r.HkcuDefault), @('HKLM', $r.HklmDefault))) {
      $hive = $pair[0]; $val = $pair[1]
      $sub = "Software\Classes\$($r.Ext)"
      if ($val) { Set-Val $hive $sub '' $val }
      elseif ((Get-Val $hive $sub '') -eq $ProgId) {
        $k = $HIVES[$hive].OpenSubKey($sub, $true)
        if ($k) { try { $k.DeleteValue('') } catch { } finally { $k.Close() } }
      }
    }
  }
  Write-Host "已按备份还原 $($bak.Extensions.Count) 个扩展名（UserChoice 需系统重新生成，重新登录后完全归位）。" -ForegroundColor Green
  return
}

# ================= 定位程序 =================
if (-not $Exe) { $Exe = Find-Sublime }
if (-not $Exe -or -not (Test-Path -LiteralPath $Exe)) {
  throw "没找到 sublime_text.exe，请用 -Exe 指定，例如：.\sublime_default_apps.ps1 -Exe 'D:\SublimeText\sublime_text.exe'"
}
$Exe = (Resolve-Path -LiteralPath $Exe).Path
$ver = (Get-Item -LiteralPath $Exe).VersionInfo.ProductVersion
Write-Host "程序: $Exe  版本 $ver" -ForegroundColor Cyan
Write-Host ("权限: " + $(if ($IsAdmin) { '管理员（可写 HKLM 层）' } else { '普通用户（仅 HKCU 层）' })) -ForegroundColor DarkGray

if (-not $DryRun) {
  Set-Val HKCU "Software\Classes\$ProgId" '' 'Sublime Text 文档'
  Set-Val HKCU "Software\Classes\$ProgId" 'FriendlyTypeName' 'Sublime Text 文档'
  Set-Val HKCU "Software\Classes\$ProgId\DefaultIcon" '' "$Exe,0"
  Set-Val HKCU "Software\Classes\$ProgId\shell\open\command" '' "`"$Exe`" `"%1`""
  Set-Val HKCU 'Software\Classes\Applications\sublime_text.exe' 'FriendlyAppName' 'Sublime Text'
  Set-Val HKCU 'Software\Classes\Applications\sublime_text.exe\shell\open\command' '' "`"$Exe`" `"%1`""
  Set-Val HKCU 'Software\Classes\Applications\sublime_text.exe\DefaultIcon' '' "$Exe,0"
  Set-Val HKCU 'Software\Classes\Applications\sublime_text.exe\SupportedTypes' $ProgId ''
  if ($IsAdmin -and -not $NoMachine) {
    Set-Val HKLM "Software\Classes\$ProgId" '' 'Sublime Text 文档'
    Set-Val HKLM "Software\Classes\$ProgId\DefaultIcon" '' "$Exe,0"
    Set-Val HKLM "Software\Classes\$ProgId\shell\open\command" '' "`"$Exe`" `"%1`""
  }
  Write-Host "第 1 层：ProgId 已注册`n" -ForegroundColor DarkGray
}

# ================= 备份 =================
$backup = [ordered]@{ CreatedAt = (Get-Date).ToString('s'); Exe = $Exe; Extensions = @() }
if (Test-Path -LiteralPath $BackupFile) {
  $old = Get-Content -LiteralPath $BackupFile -Raw | ConvertFrom-Json
  $backup.Extensions = @($old.Extensions)
}
$seen = @{}; foreach ($r in $backup.Extensions) { $seen[$r.Ext] = $true }

# ================= 逐扩展名处理 =================
$rows = @()
foreach ($ext in $Extensions) {
  $sub = "Software\Classes\$ext"
  $ucPath = "$FileExts\$ext\UserChoice"
  $uclPath = "$FileExts\$ext\UserChoiceLatest"

  if (-not $seen[$ext] -and -not $DryRun) {
    $backup.Extensions += [pscustomobject]@{
      Ext = $ext
      HkcuDefault = Get-Val HKCU $sub ''
      HklmDefault = Get-Val HKLM $sub ''
      UserChoiceProgId = Get-Val HKCU $ucPath 'ProgId'
      UserChoiceHash = Get-Val HKCU $ucPath 'Hash'
      UserChoiceLatestProgId = Get-Val HKCU "$uclPath\ProgId" 'ProgId'
      UserChoiceLatestHash = Get-Val HKCU $uclPath 'Hash'
    }
    $seen[$ext] = $true
  }

  $blocked = $false
  $layer = '-'
  if (-not $DryRun) {
    Set-Val HKCU $sub '' $ProgId
    Set-Val HKCU "$sub\OpenWithProgids" $ProgId ''
    foreach ($p in @($ucPath, $uclPath)) {
      try { Del-Key HKCU $p | Out-Null } catch { if (Test-UcpdDenied $_) { $blocked = $true } }
    }
  }

  $probe = [AssocProbe]::Exe($ext)
  if ($probe -like '*sublime_text.exe*') { $layer = 'HKCU' }
  elseif (-not $blocked -and $IsAdmin -and -not $NoMachine) {
    # 有些扩展名机器级存在空默认值，会压住 HKCU 层，需要补一次 HKLM
    if (-not $DryRun) {
      Set-Val HKLM $sub '' $ProgId
      $probe = [AssocProbe]::Exe($ext)
    }
    if ($probe -like '*sublime_text.exe*') { $layer = 'HKLM' }
  }

  $status = if ($layer -ne '-') { 'OK' } elseif ($DryRun) { '现状' } elseif ($blocked) { '需手点' } else { '失败' }
  $rows += [pscustomobject]@{ Ext = $ext; Status = $status; Layer = $layer; Probe = $probe }
  "{0,-8} {1,-7} {2,-5} {3}" -f $ext, $status, $layer, $probe
}

if (-not $DryRun -and $backup.Extensions.Count) {
  $backup.Extensions = @($backup.Extensions | Sort-Object Ext -Unique)
  $backup | ConvertTo-Json -Depth 5 | Set-Content -LiteralPath $BackupFile -Encoding UTF8
}

$okRows = @($rows | Where-Object Status -eq 'OK')
$manualRows = @($rows | Where-Object Status -eq '需手点')
$failRows = @($rows | Where-Object Status -eq '失败')
$nowRows = @($rows | Where-Object Status -eq '现状')

""
if ($DryRun) {
  Write-Host ("[DryRun] 已生效 {0} 个 ｜ 未生效 {1} 个（只读探测，不区分 UCPD 保护与需用户选择）" -f $okRows.Count, $nowRows.Count) -ForegroundColor Cyan
} else {
  Write-Host ("生效 {0} 个 ｜ 需手点 {1} 个 ｜ 失败 {2} 个" -f $okRows.Count, $manualRows.Count, $failRows.Count) -ForegroundColor Cyan
}
if ($manualRows.Count) {
  Write-Host ("需手点：" + (($manualRows.Ext) -join ' ')) -ForegroundColor Yellow
  Write-Host "  加 -Prompt 跑一次，脚本会逐个弹出系统「打开方式」框，勾「始终使用」即可。" -ForegroundColor DarkYellow
}
if ($failRows.Count) {
  Write-Host ("仍失败：" + (($failRows.Ext) -join ' ')) -ForegroundColor Red
  Write-Host "  这些类型系统要求用户亲自选一次，同样可用 -Prompt 收尾。" -ForegroundColor DarkYellow
}
if (-not $DryRun) { Write-Host "备份：$BackupFile（-Restore 可回退）" -ForegroundColor DarkGray }

# ================= 收尾：逐个弹窗解决受保护类型 =================
if ($Prompt) {
  $todo = @($rows | Where-Object { $_.Status -ne 'OK' })
  if (-not $todo.Count) { Write-Host "`n没有需要手动处理的扩展名。" -ForegroundColor Green; return }

  Write-Host "`n=== 手动接管：每个类型只需在弹窗里选 Sublime Text 并勾「始终使用」，再回终端回车 ===" -ForegroundColor Cyan
  foreach ($row in $todo) {
    $ext = $row.Ext
    $probeFile = Join-Path $env:TEMP ("sublime-assoc-probe" + $ext)
    Set-Content -LiteralPath $probeFile -Value "Sublime Text 关联测试文件 ($ext)" -Encoding UTF8
    Write-Host ("`n>>> 现在处理 {0}：弹窗里选 Sublime Text，勾「始终使用此应用」后点确定" -f $ext) -ForegroundColor Yellow
    Start-Process -FilePath "$env:SystemRoot\System32\rundll32.exe" -ArgumentList 'shell32.dll,OpenAs_RunDLL', $probeFile
    $ans = Read-Host "完成后回车继续（输入 s 跳过全部，输入 n 跳过这一个）"
    Get-Process OpenWith -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
    if ($ans -eq 's') { break }
    if ($ans -eq 'n') { continue }
    $now = [AssocProbe]::Exe($ext)
    if ($now -like '*sublime_text.exe*') { Write-Host ("    {0} 成功" -f $ext) -ForegroundColor Green }
    else { Write-Host ("    {0} 仍未生效：{1}" -f $ext, $now) -ForegroundColor Red }
    Remove-Item -LiteralPath $probeFile -ErrorAction SilentlyContinue
  }
}
