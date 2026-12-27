# 机械革命笔记本：恢复 Senary 声卡控制台 Audio Console

重装 Windows 后，设备管理器里的 Senary 声卡状态正常，想调 3.5 mm 插孔时却找不到原来的控制台。它在开始菜单里叫 **Audio Console**，在[微软商店](https://apps.microsoft.com/detail/9nlfx0dn7v4p?hl=zh-CN&gl=CN)里叫 **SenarySmartAudio**。

这台极光 X 的声卡驱动比官网提供的还新，但商店安装时提示「缺少必需的驱动程序」。最后只装了原厂声卡包里的控制台，保留了现有驱动。

> **Nahimic（纳米音效）** 可以直接从[微软商店](https://apps.microsoft.com/detail/9n36ppmp8s23?hl=zh-CN&gl=CN)安装。这台电脑的 Windows 音频进程（`audiodg.exe`）曾多次崩溃，可能与缺少这个应用有关，但尚未证实。

## 1. 只读检查

先在开始菜单搜索 `Audio Console`。如果已经能打开，就不用重装。搜不到时，用当前账户打开普通 Windows PowerShell，运行：

```powershell
Get-CimInstance Win32_PnPSignedDriver -Filter "DeviceName='Senary Audio'" |
    Format-List DeviceName, DriverVersion, HardwareID
Get-PnpDevice -PresentOnly -FriendlyName 'Senary Audio','Senary HSA' |
    Format-Table FriendlyName, Status -AutoSize
Get-AppxPackage -Name 'SenaryTechnologyLimited.SenarySmartAudio' |
    Format-Table Name, Version, Status -AutoSize
```

记下 `DriverVersion`。本例中 `Senary Audio` 和 `Senary HSA` 的状态都是 `OK`，最后一条命令没有输出。电脑里还留着应用文件，但当前账户没有注册控制台，所以开始菜单里找不到它。

**同一款极光 X 有不同的声卡。** 如果设备管理器里是 Realtek，别装这份控制台。若 Senary 设备缺失、带黄色感叹号或完全无声，先按机身序列号核对驱动。下面的方法只处理控制台缺失。

## 2. 从原厂声卡包里单独安装控制台

本次用的 `2.45.13.0` 版控制台要求配套驱动至少为 `3.48.29.0`。使用[仓库里的原厂声卡包](./Drivers/8.Senary_Audio_3.48.30.14_UWP2.45.13.0.zip)，也可以从[机械革命官网](https://driver.mechrevo.com/d.mechrevo.com/driver/MECHREVO2024/Intel_RPL_Refresh/8L_H55/8.Senary_Audio_3.48.30.14_UWP2.45.13.0.zip)下载同一份 ZIP。

本次在[机械革命下载中心](https://www.mechrevo.com/cn/downloads?serial=rR6Snr&display_product=ji-guang-x&author=278)选择「游戏笔记本 → 极光 → 极光 X → AQ/IQ」，在第 2 页找到「Senary 声卡驱动」。其他机型请按自己的型号查找。

原厂 ZIP 里有两个目录。**只恢复控制台时，把 `2.UWP_2.45.13.0` 整个文件夹解压到空目录。** 不要直接在压缩包里运行脚本。

| 目录 | 用途 | 本次操作 |
| --- | --- | --- |
| `1.Audio_3.48.30.14` | 声卡驱动及配套组件 | 保留现有 `3.48.62.11`，不运行这里的 `install.bat` |
| `2.UWP_2.45.13.0` | 声卡控制台、许可证和安装脚本 | 只用这个目录 |

进入解压后的 `2.UWP_2.45.13.0`，在资源管理器地址栏输入 `powershell` 并回车。先核对应用包签名：

```powershell
Get-AuthenticodeSignature -FilePath .\*.appx |
    Format-List Status, @{Name='Issuer'; Expression={$_.SignerCertificate.Issuer}}
```

本例只有一个应用包，`Status` 为 `Valid`，签发方为 `Microsoft Marketplace CA G 028`。签名无效或来源不明就停止。**保留原厂目录里的 5 个文件，不要混入其他版本。** 安装脚本会在同一目录里查找 `.appx` 和许可证 `.xml`。

要让所有账户都能用，先让其他已登录的用户保存工作并注销。右键单击同一目录下的 `InstallUWP.bat`，选择**「以管理员身份运行」**。脚本会直接调用 [DISM 预配应用](https://learn.microsoft.com/zh-cn/windows-hardware/manufacture/desktop/dism-app-package--appx-or-appxbundle--servicing-command-line-options?view=windows-11#add-provisionedappxpackage)，没有预演步骤。

Windows 会在已有账户下次登录、新账户首次登录时为它们注册应用。直接双击 `.appx` 只给当前账户安装。

## 3. 验证安装结果

按 `Win` 搜索 `Audio Console`。本次安装后就能搜到，无需重启。若暂时没有入口，保存工作，注销并重新登录，再用第 1 步的命令检查当前账户。预期应用版本为 `2.45.13.0`，状态为 `Ok`，声卡驱动版本与安装前一致。

要确认是否为整台电脑预配成功，在**管理员 Windows PowerShell** 中运行：

```powershell
Get-AppxProvisionedPackage -Online |
    Where-Object DisplayName -eq 'SenaryTechnologyLimited.SenarySmartAudio' |
    Format-List DisplayName, Version, PackageName
```

能查到对应包，才说明系统里已有预配记录。若只在第 1 步查到应用，不能据此判断其他账户也能用。窗口一闪而过且两处都没查到时，先到「事件查看器 → 应用程序和服务日志 → Microsoft → Windows → AppXDeployment-Server → Operational」按安装时间查错，不要反复装声卡驱动。

最后打开控制台，插入实际要用的 3.5 mm 耳机或耳麦，检查设备类型和麦克风选项。控制台能搜到只说明应用已注册，具体有哪些插孔选项还要看机型和驱动。

## 商店为什么提示缺少驱动？

2026-12-27 在机械革命极光 X（`GM6AQ7C`，Windows 11 25H2 x64）上排查时，声卡硬件 ID 包含 `VEN_14F1&DEV_1F87&SUBSYS_1D053005`。商店两次在「正在验证依赖项」阶段失败，`Microsoft-Windows-Store/Operational` 日志里的错误码是 `0x803FB005`。

提示中列出的 `Senary-cisstrtU_base.inf` 和 `Audio_Device-cisstrtU_base.inf` 是同一组匹配条件，满足其中一项即可，不需要分头去下载两个文件。单看错误码也不能断定缺哪个驱动。

对照原厂应用清单和当时[微软商店中国区的安装包信息](https://displaycatalog.mp.microsoft.com/v7.0/products/9NLFX0DN7V4P?market=CN&languages=zh-cn,en-us)，差别在[最低驱动版本](https://learn.microsoft.com/zh-cn/windows-hardware/drivers/install/pairing-app-and-driver-versions)：

| SenarySmartAudio 版本 | 要求的最低驱动版本 | 本机 `3.48.62.11` |
| --- | --- | --- |
| `2.45.13.0`（原厂包） | `3.48.29.0` | 满足 |
| `2.45.47.0`（当时商店要求最低的一版） | `3.48.99.1000` | 不满足 |
| `3.38.0.0`（当时商店最新版） | `4.66.0.1000` | 不满足 |

当时商店列出的 25 个 x64 正式包都不适用，Windows 更新也没有为这台机器提供新版声卡驱动。换回官网的 `3.48.30.14` 仍然达不到商店的要求。安装原厂控制台后，系统预配和当前账户注册都成功了，`Senary Audio` 仍为 `3.48.62.11`。

## 随仓库提供的文件和校验方法

在 [Drivers](./Drivers/) 里，**只有原厂声卡包包含控制台**。恢复控制台不需要安装或还原驱动。

| 附件 | 内容 |
| --- | --- |
| [机械革命原厂声卡包 3.48.30.14](./Drivers/8.Senary_Audio_3.48.30.14_UWP2.45.13.0.zip) | 包含声卡驱动和 Audio Console 2.45.13.0。控制台、许可证和安装脚本都在包内的 `2.UWP_2.45.13.0` 目录。 |
| [极光 X GM6AQ7C 驱动备份 3.48.62.11](./Drivers/GM6AQ7C_Senary_3.48.62.11_DriverStore_2026-12-27.zip) | 从本机 Windows 驱动仓库备份的 Senary 基础驱动、机型扩展、HSA、音频服务、音效组件和 OED 扩展。没有控制台，也不含完整的 Intel 智音驱动。 |

[SHA256SUMS.txt](./Drivers/SHA256SUMS.txt) 列出了两个压缩包的校验值。在 `Drivers` 目录打开 PowerShell，运行以下命令，把输出的 `Hash` 与清单中同名文件的值对照：

```powershell
Get-FileHash -Algorithm SHA256 -Path '.\*.zip' |
    Format-List Path, Hash
```

原厂 ZIP 的 SHA-256 为 `2FF6478EA472D6904B984AE56F7EE98071A460B5A2CF5233D077E7AA2983710F`。若校验值不同，先核对下载来源和版本，不要直接运行安装脚本。
