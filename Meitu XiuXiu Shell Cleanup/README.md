# 美图秀秀：清理右键菜单和「打开方式」

保留美图秀秀主程序，移除美图看看和资源管理器里的美图入口。仅在 **64 位 Windows、美图秀秀 7.9.1.5** 上验证过。检测到更高版本目录时，脚本会停止清理。

## 1. 只读检查

在[清理脚本](./Meitu%20XiuXiu%20Shell%20Cleanup.ps1)所在目录打开 64 位 Windows PowerShell。以下命令中的 `-ExecutionPolicy Bypass` 只对本次启动的 PowerShell 进程生效。

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File '.\Meitu XiuXiu Shell Cleanup.ps1' -Mode Inspect
```

核对 `InstallRoot`：这个目录下应同时有启动器 `XiuXiu.exe` 和版本目录 `7.9.1.5`。如果没找到安装记录、找到多份或路径不对，在 `Inspect` 和 `Clean` 命令末尾加上 `-InstallRoot '实际安装根目录'`，重新检查后再清理。

## 2. 清理系统入口

**先保存图片。** 清理时会删除美图看看的 `MTXXPhotoViewer.exe`，脚本不做完整备份。若以后还要用看看，请先保留同版本安装包。

脚本依次执行以下操作：

1. 正常关闭秀秀和看看的窗口，再结束残留的美图后台服务进程。窗口等待保存时，脚本停止。
2. 将版本目录里的 `XiuXiuMaintenance.exe` 改名为 `XiuXiuMaintenance.exe.disabled`，删除同目录的 `MTXXPhotoViewer.exe`。
3. 清理美图专属文件类型、打开方式候选项与使用历史、注册应用和传统右键菜单。保留其他软件的候选项及用户的默认程序选择。
4. 移除当前账户的编辑、助手、看图、打印四个美图右键扩展包，然后重新扫描系统入口。

用同一 Windows 账户以管理员身份打开 64 位 Windows PowerShell，切换到脚本目录。修改 `HKLM` 下的右键菜单需要管理员权限。以下两条命令只选一条。

默认保留旧版目录：

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File '.\Meitu XiuXiu Shell Cleanup.ps1' -Mode Clean
```

如果还要删除整个 `7.9.0.1` 目录，先确认里面没有要保留的文件，再改用：

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File '.\Meitu XiuXiu Shell Cleanup.ps1' -Mode Clean -RemoveOld7901
```

## 3. 重新启动并验证

回到普通权限的 PowerShell，在脚本目录运行以下命令。粘贴路径时不要带引号。等待 30 秒后，检查秀秀能否正常打开，以及右键菜单是否又出现了美图入口。

```powershell
$root = (Get-Item -LiteralPath (Read-Host '粘贴 Inspect 输出的 InstallRoot')).FullName
Start-Process "$root\XiuXiu.exe" -WorkingDirectory $root
Start-Sleep -Seconds 30
$editor = Get-Process XiuXiu | Where-Object Path -eq "$root\7.9.1.5\XiuXiu.exe"
$editor | Select-Object MainWindowTitle, Responding, Path
powershell.exe -NoProfile -ExecutionPolicy Bypass -File '.\Meitu XiuXiu Shell Cleanup.ps1' -Mode Inspect -InstallRoot $root
```

预期主窗口标题为“美图秀秀”，`Responding` 为 `True`。检查结果应为：

| 字段 | 预期值 |
|---|---|
| RemainingEntries | 0 |
| EditorPresent、DisabledCopyPresent | True |
| MaintenancePresent、ViewerPresent | False |
| Old7901Present | 删除旧版后为 False |

<details>
<summary>可选：验证后关闭秀秀和后台服务</summary>

验证完成后，在同一窗口执行：

```powershell
if ($editor -and !$editor.HasExited) {
    [void]$editor.CloseMainWindow()
    if (!$editor.WaitForExit(15000)) { throw '请先在秀秀窗口中保存并退出' }
}
Get-Process MTXXServiceProcess -ErrorAction SilentlyContinue |
    Where-Object Path -eq "$root\7.9.1.5\MTXXServiceProcess.exe" |
    Stop-Process
```

</details>

## 恢复维护程序

退出秀秀后，在有安装目录写入权限的 PowerShell 中运行以下命令。它只把维护程序改回原名，不会还原已删除的文件、注册表项或扩展包。要恢复美图看看，请使用同版本安装包。

```powershell
$root = (Get-Item -LiteralPath (Read-Host '粘贴 Inspect 输出的 InstallRoot')).FullName
Rename-Item -LiteralPath (Join-Path $root '7.9.1.5\XiuXiuMaintenance.exe.disabled') -NewName 'XiuXiuMaintenance.exe'
```

## 为什么要禁用维护程序？

在 7.9.1.5 上，启动秀秀时会调用 `XiuXiuMaintenance.exe`，后者会启动 `MTXXPhotoViewer.exe` 注册图片关联。只清理注册表，下一次启动时入口可能又会出现。脚本保留自动更新设置，升级后如果菜单重新出现，请先核对新版本，别直接套用旧版清理命令。
