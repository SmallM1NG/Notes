# Notes

这里记录了我日常遇到的问题以及解决办法，还有一些实用小技巧，笔记什么的。放在独立目录里，相关脚本和使用说明也放在一起。

## 快速跳转

| 笔记 | 适用场景 |
| --- | --- |
| [机械革命笔记本：修复双屏 ICC 校色文件关联](./Mechrevo%20LAPTOP%20ICC%20Profile%20Repair/README.md) | 外接显示器设为主屏后，电竞控制台把内屏的出厂校色文件关联到了外屏，或内屏校色文件丢失。 |
| [机械革命笔记本：恢复 Senary 声卡控制台 Audio Console](./Mechrevo%20LAPTOP%20Senary%20Audio%20Console%20Repair/README.md) | 重装系统后找不到 3.5 mm 插孔设置，声卡正常，微软商店安装 SenarySmartAudio 却提示缺少驱动。 |
| [美图秀秀：清理右键菜单和「打开方式」](./Meitu%20XiuXiu%20Shell%20Cleanup/README.md) | 想保留美图秀秀主程序，移除美图看看和资源管理器里的美图入口。 |
| [Microsoft Edge：排查 Pinpoint 媒体控件实验引起的 CPU 高占用](./Disable%20Microsoft%20Edge%20Pinpoint/README.md) | 访问音视频网站后，Edge 浏览器主进程持续占用 CPU，切换标签页后占用仍不下降。 |
| [Windows：WinNAT 默认划走的端口让本机服务起不来](./Windows%20NAT%20Dynamic%20Port%20Exclusion/README.md) | 本机服务绑定固定端口失败，`netstat` 看不到占用进程，端口落在 WinNAT 划出的 TCP 排除段里。 |
| [VRChat Creator Companion：阻止 VCC 扫描编辑器时弹出 Unity Hub](./VCC%20Unity%20Hub%20Popup%20Fix/README.md) | 启动 VCC、刷新项目或切换设置页面时，Unity Hub 主窗口反复弹出。 |
| [ChatGPT 桌面版：让 Codex 使用系统代理](./ChatGPT%20Desktop%20System%20Proxy/README.md) | 开了系统代理，网页版能正常聊天，桌面版发消息却反复提示「正在重新连接」。 |
| [Visual Studio Code：迁移扩展安装目录](./VS%20Code%20Extensions%20Migration/README.md) | 想把已安装的 VS Code 扩展移出系统盘，以后新装的扩展也放到新目录。 |
| [PyCharm：迁移缓存和日志目录](./PyCharm%20Cache%20Migration/README.md) | 想把 PyCharm 的缓存、索引和日志移到其他盘，同时保留本地历史记录。 |

运行脚本前，请先核对笔记中的系统环境和软件版本。仓库里的 PowerShell 脚本都支持只读检查，确认问题后再执行清理或修复。

## 许可证

仓库中的原创笔记和脚本采用 [MIT 许可证](./LICENSE)。[Senary 驱动和控制台附件](./Mechrevo%20LAPTOP%20Senary%20Audio%20Console%20Repair/Drivers/)中的第三方软件和原厂脚本适用各自的许可条款，不在 MIT 许可范围内。
