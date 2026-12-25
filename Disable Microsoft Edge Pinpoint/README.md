# Microsoft Edge：排查 Pinpoint 媒体控件实验引起的 CPU 高占用

如果在 Windows 上用 Edge 访问音视频网站后，切换标签页仍然看到浏览器主进程持续占用 CPU，可以试着单独禁用 Pinpoint 的媒体控件实验。这个参数不针对视频播放、硬件加速或全局媒体控件界面。

**同一版本的 Edge 也可能启用不同的实验。** 先对比加参数前后的表现。如果没有改善，恢复原来的启动方式即可。

## 1. 先确认是哪个进程在忙

在 Edge 里按 `Shift + Esc` 打开浏览器任务管理器，找到「浏览器」这一行。可以右键单击表头，显示进程 ID，再按 PID 到 Windows 任务管理器的「详细信息」里核对。不要把所有 Edge 进程的合计占用拿来和单个线程比较。

等页面加载完，切到其他标签页，观察一段时间。在 Windows 任务管理器中，单个线程满载时约占整机 CPU 的 `100% ÷ 逻辑处理器数量`。逻辑处理器数量可在「性能 → CPU」查看。这个比例只是线索，不能据此认定是 Pinpoint。

如果持续占用 CPU 的是「浏览器」，可以继续尝试下方方法。如果主要是视频标签页、GPU 进程或某个扩展在忙，先排查对应进程。

## 2. 只禁用媒体控件实验

下面两种方法任选一种。先保存未提交的网页内容。**带参数启动前，需要完全退出要测试的 Edge。** 如果后台进程还在，Edge 可能只打开一个新窗口，沿用原来的启动参数。

### 方法一：复制现有快捷方式（推荐）

复制平时使用的 Edge 快捷方式，保留原件。如果没有快捷方式，在要测试的 Edge 中打开 `edge://version`，复制「可执行文件路径」，用它在桌面右键选择「新建 → 快捷方式」。

右键单击新快捷方式，打开「属性 → 快捷方式」。**保留「目标」里的原路径和已有参数**，在末尾加一个空格，再粘贴以下参数。参数应放在路径的引号外面。

```text
--disable-features=EdgePinpointJustInTimeDynamic_MediaControlsStable
```

如果目标里已有 `--disable-features=`，只需在该列表末尾追加 `,EdgePinpointJustInTimeDynamic_MediaControlsStable`，不要重复添加开关。

保存后完全退出 Edge，再用新快捷方式启动。以后如果先从任务栏或其他软件打开链接，Edge 不一定会带上这个参数。

### 方法二：用 PowerShell 临时启动

无需管理员权限。先让要测试的 Edge 窗口保持打开，运行下面的命令获取程序路径。如果同时打开了多个版本，或无法自动识别路径，请改用方法一。

```powershell
$edgePath = $null
$paths = @(Get-Process -Name msedge -ErrorAction SilentlyContinue |
    Where-Object { $_.MainWindowHandle -ne 0 -and $_.Path } |
    Select-Object -ExpandProperty Path -Unique)
if ($paths.Count -eq 1) {
    $edgePath = $paths[0]
    $edgePath
} else {
    Write-Warning '无法确定要启动的 Edge，请使用快捷方式。'
}
```

核对输出路径是否与 `edge://version` 中的「可执行文件路径」一致。确认后退出 Edge，在**同一个 PowerShell 窗口**运行：

```powershell
if (-not $edgePath -or -not (Test-Path -LiteralPath $edgePath -PathType Leaf)) {
    Write-Warning '未找到 Edge，请重新获取路径。'
} elseif (Get-Process -Name msedge -ErrorAction SilentlyContinue | Where-Object { $_.Path -eq $edgePath }) {
    Write-Warning '该版本的 Edge 仍在运行，请完全退出后再试。'
} else {
    & $edgePath '--disable-features=EdgePinpointJustInTimeDynamic_MediaControlsStable'
}
```

如果关掉所有窗口后 Edge 仍在运行，可在 Edge 设置里搜索「启动增强」和「后台」，记录原设置，临时关闭相关选项后再退出。测试结束后可恢复原设置。

## 3. 验证和恢复

打开 `edge://version`，在「命令行」中查找 `EdgePinpointJustInTimeDynamic_MediaControlsStable`，确认它在 `--disable-features` 列表里。看到参数只能证明启动时传入了它，是否改善还要看实际占用。

回到之前出现问题的页面，尽量保持相同的播放内容、画质和后台负载。等播放稳定后，比较「浏览器」进程的 CPU 占用，再试试系统媒体控件能否暂停和恢复播放。如果只是重启后短暂好转，换回原来的启动方式再做一次对照。

**恢复默认启动方式**：完全退出 Edge，用原快捷方式重新打开即可。若不再需要测试入口，删除副本就行。删除快捷方式不会改变已在运行的进程。

## 排查背景

最初在 Windows 版 Edge `159.0.4402.70` 和 `159.0.4402.78` 上排查这个问题时，用对应版本的微软调试符号还原主线程调用栈，发现定时器反复执行以下调用链：

```text
CrBrowserMain
└─ RepeatingTimer::RunUserTask
   └─ SessionNavigationsActivityTracker::OnTriggerTimerElapsed
      └─ SessionNavigationsActivityTracker::ShouldTrigger
         └─ EvaluateConditionExpression
            └─ SafeEvaluateExpression
               └─ PrefServiceValueResolver::ResolveExpression
```

将主线程反复计算的条件表达式与 Edge 实验配置比对后，定位到 `PinpointMediaControlsStableAB`。这条规则会检查 YouTube、哔哩哔哩等媒体网站的访问记录和浏览器偏好设置。

当时 `triggerDelaySec` 为 `0`，还有一项数据迁移条件没有满足。推测定时器在零延迟下反复计算这条条件表达式，但没有单独改变延迟或迁移条件做对照，不能确定是哪一项导致了循环。

### 为什么不直接在设置里关？

排查 `159.0.4402.78` 时，在 `edge://settings`、`edge://flags` 和[微软 Edge 策略列表](https://learn.microsoft.com/en-us/deployedge/microsoft-edge-policies)里都没找到这项实验的独立开关。`edge://flags/#edge-global-media-controls-updated-ui` 调整的是媒体面板样式，和这里反复执行的条件判断是两回事。

这次只用了[启动参数覆盖实验设置](https://chromium.googlesource.com/chromium/src/+/main/base/feature_list.h)，没有改本地实验配置，也没有禁用整个 Pinpoint 框架。实验分组和内部名称可能随版本变化。升级后可查看 [Edge 稳定版更新日志](https://learn.microsoft.com/en-us/deployedge/microsoft-edge-relnote-stable-channel)，再用原快捷方式复测，确认是否还需要这个参数。
