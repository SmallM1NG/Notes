# 机械革命笔记本：修复双屏 ICC 校色文件关联

外接显示器设为主屏时，在电竞控制台里切换「色彩校正」，可能把内屏出厂校色文件关联到外屏。即使两块屏幕都显示使用 sRGB，外屏也可能还留着错误关联。

## 1. 只读检查

在 Windows 本地桌面接好两块屏幕，按 `Win + P` 选择「扩展」。在[修复脚本](./Mechrevo%20LAPTOP%20ICC%20Profile%20Repair.ps1)所在目录打开 PowerShell 7，运行以下命令，无需管理员权限。

```powershell
pwsh -NoProfile -File ".\Mechrevo LAPTOP ICC Profile Repair.ps1"
```

先看内屏的 `Effective` 是否指向本机出厂文件，再看外屏的 `Effective`、`SystemICC`、`UserICC` 和 `Snapshot` 中有没有这份文件。外屏可以使用自己的 ICC，不必改成 sRGB。**内屏用对了文件，外屏也没有误用或残留关联，就到这里为止。**

| 输出 | 怎么看 |
|---|---|
| Target | 硬件 ID / 当前驱动注册表编号。用本次输出，勿照搬示例 |
| Display、Primary | Windows 桌面设备名和主屏状态。可在 Windows 设置的「系统 → 屏幕 → 标识」中核对 |
| Effective | 对该屏幕调用 GetICMProfile 得到的当前文件。空白表示读取失败 |
| SystemICC、UserICC | 系统和当前用户的配置关联 |
| PerUser、Snapshot | 是否使用用户设置及用户配置快照。快照本身不能证明配置在生效 |
| OEM candidates | 常见 OEM 目录下通过基本文件头检查的候选。空文件和异常文件会标为警告 |

## 2. 预演修复

仅在确认内屏专属文件缺失或关联错误时继续。脚本不会自动判断哪块是内屏。请用本次扫描的两个 `Target`，不要照抄文末案例的编号。

优先选用本机出厂备份或控制台提供的原始文件。文件头检查通过只能说明格式符合基本要求，不能证明文件适合这块面板。若有多个候选，请核对面板和机器来源；无法确认时，先向厂商索取文件。

按提示输入内屏和外屏的 `Target`，再粘贴原始 ICC 或 ICM 文件的完整路径，不带引号。`-WhatIf` 只显示计划，不写入系统。

```powershell
$panel = Read-Host 'Internal Target'
$external = Read-Host 'External Target'
$icc = Read-Host 'Full path to the original ICC or ICM'
pwsh -NoProfile -File ".\Mechrevo LAPTOP ICC Profile Repair.ps1" -Repair -Internal $panel -External $external -Profile $icc -WhatIf
```

核对 `Source`、`Install missing file` 和每项 `Action`。如果无需改动，脚本会直接验证当前配置。若计划要改的设备不对，请停止操作。

## 3. 执行修复并验证

用**同一 Windows 账户**以管理员身份打开 PowerShell 7，切换到脚本目录。新窗口不会继承上一步的变量，请先重新运行整段预演命令，再在同一窗口执行：

```powershell
pwsh -NoProfile -File ".\Mechrevo LAPTOP ICC Profile Repair.ps1" -Repair -Internal $panel -External $external -Profile $icc
```

操作期间不要插拔显示器、切换主屏或操作电竞控制台。看到 `Verified` 后，核对内屏文件名和外屏实际使用的路径。重启后可以再做一次只读检查。

这里只验证 Windows 传统 ICC 关联。实际色准、显卡 LUT 是否加载，以及 HDR 和应用自身的色彩处理，都不在检查范围内。

## 备份与恢复

**写入失败不会自动回滚。** 如果没看到 `Verified`，请保留输出和备份，重新做只读检查，确认哪些改动已经生效。

脚本只在有改动时备份，默认位置是脚本旁的 `Backups`，可用 `-BackupRoot` 指定其他可写目录。备份包含 `before.json`、已有设备注册表项的 `.reg` 导出和源文件副本。请勿公开这些文件。

撤销前先核对当前 `Target`。按 `before.json` 中的 `Changes` 逐项检查 `Key`、`Value` 和 `Previous`，只还原实际改过的值。`Previous` 为 `null` 时，移除本次新增的值；有原值时，按 `REG_MULTI_SZ` 还原。不要整份导入设备注册表，尤其是在更新驱动或设备编号变化后。

`FileWasMissing` 为 `true` 表示修复前系统缺少这个文件。如果脚本已安装该文件，除非确认没有设备再使用它，否则请保留。

## 手动处理与预防

没有可信源文件时，先向厂商索取本机面板对应文件。已有可信文件可通过 Windows 颜色管理（colorcpl.exe）分别检查当前用户与「高级 → 更改系统默认值」中的设备列表，移除外屏上的内屏关联，向内屏添加并设为默认。不要删除仍供内屏使用的系统文件。完成后重新只读检查。

在受影响的版本中，外屏为主屏时避免操作控制台的「标准」和「校准」。如必须使用控制台，先切换为仅电脑屏幕，操作后恢复扩展并核验。此做法减少选错屏幕的机会，不能保证解决文件安装异常。

<details>
<summary>脚本会改哪些关联？什么情况下会停止？</summary>

通过活动显示器的设备 ID 定位注册表，用当前扫描的两个 Target 操作。只修复选定的一对屏幕，保留主屏选择、PerUser 开关、控制台配置和其他显示器的关联。

校验 RGB 显示器配置文件头、大小和标签数量。仅支持由英文字母、数字、下划线和连字符组成的 OEM 文件名及 .icc/.icm 扩展名，拒绝 sRGB、wsRGB 开头的名称。常见七位面板前缀必须匹配所选内屏。不要重命名来绕过检查。

系统已有同名不同内容文件、待修改的关联含其他配置、设备标识不明确时停止。遇到需要保留的多配置列表，请在 Windows 颜色管理中逐项处理。

有改动才备份。若系统文件缺失，通过 InstallColorProfile 安装，再核对 SHA-256。若安装失败则停止，不强制覆盖。

恢复内屏系统关联，已启用用户配置时同步内屏用户关联。只删除外屏指向该文件的系统关联、用户关联和用户快照。使用注册表直接修复已知关联，随后重新调用 GetICMProfile 验证。不会强制给外屏指定 sRGB。

无需写入时只核验。异常会报错，使用 pwsh -File 时失败返回非零退出码。预演成功仅表示生成了计划，不能证明管理员写入已成功。

</details>

## 本机复现记录

复现环境为机械革命极光 X（GM6AQ7C），电竞控制台 Service 5.17.51.15，GCUService.exe 1.0.2.70。内屏为 CSW1652，外屏为 G72（SAC2700）。以下编号只属于本次记录。

| 时间或操作 | 内屏 0004 | G72 0003 |
|---|---|---|
| 第一次修复前 04:04 | 无系统关联 | 系统关联、用户关联及快照均指向内屏 ICM |
| 第一次修复并重启后 | 实际使用出厂 ICM | 实际使用默认 sRGB，错误关联已清除 |
| G72 为主屏，依次点「标准」「校准」后，05:21 备份 | 系统仍关联出厂 ICM，实际回退至 sRGB | 系统再次关联内屏 ICM，实际使用 sRGB |
| 恢复文件、清除 G72 错误关联后 | 实际使用原厂 ICM | 实际使用默认 sRGB，已无错误关联 |

两次备份日期均为 2026-12-25。复发时 Windows 颜色目录中缺少对应文件，控制台源文件仍在，大小 19,948 字节。修复后系统副本与源文件 SHA-256 一致。

### 触发方式

1. 笔记本连接外屏，双屏扩展，将外屏设为 Windows 主显示器。
2. 记录两屏当前配置，进入机械革命电竞控制台 → 显示设置 → 色彩校正。
3. 本例依次点击「标准」和「校准」后出现上述异常。没有在两个按钮之间取样，无法单独归因到某一次点击。此为复现记录，正常机器无需试点。
4. 对比操作前后的 Effective、SystemICC、UserICC 和系统颜色目录。重启本身在本例中没有触发复发。

### 为什么怀疑控制台

对本机 GCUService.exe 的 .NET IL 检查发现，MySettingManager::DisColorCalibration 会调用 DissociateProfile；OnColorCalibration 的路径包含 UnInstallProfile、InstallProfile、SetMonitorProfile。ColorProfileControl::SetMonitorProfile 在 IL_0017 包含日志字符串 “First, find the primary adaptor.”，随后通过 EnumDisplayDevices 选择主适配器下的活动显示设备，并在 IL_00f5 调用 WcsSetDefaultColorProfile。该段目标选择代码没有按内屏硬件 ID 限定设备。偏移量仅适用于所查版本。

这能解释为何主屏是外屏时会错绑。未捕获当次安装函数的返回值，不能断言文件丢失的直接原因，也没有证据表明所有版本都受影响。此次涉及「色彩校正」，不要和「显示功能 → 色彩增强」混淆。

[机械革命控制台使用说明](https://www.bilibili.com/opus/525645508170994170)介绍了恢复出厂校色文件的用途。[第三方排障记录](https://ycoemxt.cn/23439.html)涉及校色文件缺失和空文件。未找到明确复现同一双屏错绑流程的独立报告或厂商公告。
