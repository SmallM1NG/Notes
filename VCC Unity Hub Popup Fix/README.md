# VRChat Creator Companion：阻止 VCC 扫描编辑器时弹出 Unity Hub

在 Windows 上启动 VRChat Creator Companion（VCC）、刷新项目或切换设置页面时，明明没点「安装 Unity」，Unity Hub 的主窗口却反复弹出来，VCC 也会跟着卡一会儿。

如果已经装好 Unity，VCC 也能识别项目所需的编辑器，可以让 VCC 直接使用已有的编辑器记录，不再通过 Hub 自动查找。**这样做也会跳过 VCC 启动时的依赖检查。** 如果还在首次配置环境，或需要 VCC 帮你安装编辑器，先不要改。

## 1. 确认弹窗是否由 VCC 触发

记下弹窗时间，在资源管理器地址栏分别粘贴下面的路径，核对两边同一时间的日志。第一处是目录，打开最近更新的日志文件即可。

| 位置 | 查找内容 |
| --- | --- |
| `%LOCALAPPDATA%\VRChatCreatorCompanion\Logs\` | `Loaded X editors from Unity Hub`，其中 `X` 是编辑器数量，搜索 `from Unity Hub` 即可 |
| `%APPDATA%\UnityHub\logs\info-log.json` | `CLI start` 中的 `headless: 'editors'`，以及随后包含 `mainWindow` 的 `Reveal budget elapsed` 记录 |

如果每次在 VCC 里刷新项目，Hub 都收到查询编辑器的命令，随后又显示主窗口，就符合这篇笔记里的情况。如果只在打开 Unity 项目、登录账号或处理许可证时弹窗，先确认 Hub 提示的内容，不要直接跳过检查。

## 2. 备份并修改 VCC 配置

先打开 VCC 的 `Settings → Unity Editors`，确认项目需要的 Unity 版本都在列表里。缺少哪个版本，就先添加对应安装目录下的 `Editor\Unity.exe`。

完全退出 VCC，在任务管理器的「详细信息」中确认 `CreatorCompanion.exe` 已结束，避免退出时覆盖修改。将下面的路径粘贴到资源管理器地址栏：

```text
%LOCALAPPDATA%\VRChatCreatorCompanion\
```

复制一份 `settings.json`，将副本命名为 `settings.json.bak`。如果已有同名备份，给新副本加上日期，保留旧备份。建议先在资源管理器里打开「文件扩展名」，以免改错文件。

用文本编辑器打开原来的 `settings.json`，找到下面三个字段，按示例修改它们的值。**不要用这段内容覆盖整个文件，也不要重复添加同名字段。** 如果找不到这些字段，先核对 VCC 版本和配置格式。

```json
{
  "pathToUnityHub": "",
  "skipUnityAutoFind": true,
  "skipRequirements": true
}
```

| 字段 | 作用和影响 |
| --- | --- |
| `pathToUnityHub` | 清空 VCC 保存的 Hub 程序路径。以后要安装编辑器，直接打开 Unity Hub。 |
| `skipUnityAutoFind` | 跳过自动查找。新装的 Unity 版本需要在 `Settings → Unity Editors` 中手动添加。 |
| `skipRequirements` | 跳过启动时的前置依赖检查。以后重装或移除依赖时，需要自行确认环境是否完整。 |

保留 `preferredUnityEditors` 和其他设置。无需手填 `unityEditors`，也不用改项目文件、Unity Hub 配置或系统注册表。

## 3. 验证和恢复

重新启动 VCC，重复之前会触发弹窗的操作。检查 Hub 是否还会弹出，并对照日志，确认这次操作没有再次触发 `headless: 'editors'`。如果 Hub 已经在后台运行，日志里可能有其他记录，不必要求整个文件都没有变化。

再检查 `Settings → Unity Editors` 中的版本是否齐全，试着从 VCC 打开一个现有项目。VCC 可以直接启动已登记的 `Unity.exe`。这项改动不关闭 Unity 的许可证校验，也不需要重新配置 VPM 包仓库。

**恢复原设置**：完全退出 VCC，将修改前的备份复制回原目录并命名为 `settings.json`，再启动 VCC。如果后来还改过其他设置，只从备份中取回上面三个字段的原值，避免把后续改动一起还原。升级 VCC 或 Unity Hub 后，也可以这样恢复自动查找，再检查弹窗是否复现。

## 为什么只关自动查找还会弹窗？

最初排查使用的是 VCC `2.4.5` 和 Unity Hub `3.22.6`。VCC 会执行类似 `Unity Hub.exe -- --headless editors -i` 的命令来查询已安装的编辑器。虽然命令带了 `--headless`，Hub 日志里仍能看到下面两条相邻的记录：

```text
CLI start { headless: 'editors', installed: true, ... }
BaseWindow: Reveal budget elapsed before the first web paint — showing the window { windowName: 'mainWindow', budgetMs: 500 }
```

这个版本的 Hub 创建了主窗口，等待首次绘制超时后又主动把窗口显示出来。这解释了为什么只是在 VCC 里刷新项目，也会看到 Hub 弹窗。

第一次只将 `skipUnityAutoFind` 设为 `true`，保留了 `pathToUnityHub`。重启后，VCC 仍然调用了 Hub，还清空了手填的 `unityEditors`。这个版本的 VCC 用本地数据库维护编辑器列表。

Windows 注册表中的 `HKLM\SOFTWARE\Unity Technologies\Hub` 还可能保留 `InstallLocation`。考虑到 VCC 可能重新找到 Hub，第二次同时清空了路径并跳过启动依赖检查。重启后弹窗消失，原有编辑器仍能识别。由于这两项是一起改的，不能据此断定每个版本都必须关闭依赖检查。
