# ChatGPT 桌面版：让 Codex 使用系统代理

开了系统代理，网页版能正常聊天，桌面版发消息却反复提示「正在重新连接」。如果不想开 TUN，可以先让桌面版内置的 Codex 使用系统代理，不用在配置里填写代理地址和端口。

## 1. 找到用户配置

先确认系统代理已经开启且可用。等正在运行的任务结束后，完全退出 ChatGPT。Windows 上如果托盘里还有图标，右键选择「退出」。

在 Windows 资源管理器地址栏输入 `%USERPROFILE%\.codex`，macOS 则在 Finder 里按 `Command + Shift + G`，输入 `~/.codex`。如果设置过 `CODEX_HOME`，打开它指向的目录。

用文本编辑器打开 `config.toml`，修改前先复制一份备份。没有这个文件就新建一个，注意别保存成 `config.toml.txt`。**要改的是用户配置，项目目录下的 `.codex/config.toml` 不能启用这个选项。**

## 2. 启用系统代理

如果已有 `[features]`，只在这一节里加上 `respect_system_proxy = true`。已有同名设置就把值改成 `true`。没有 `[features]` 时，才把下面两行追加到文件末尾：

```toml
[features]
respect_system_proxy = true
```

不用再加 `system_proxy_fallback`。它默认开启，用于部分登录和云端配置请求失败后的重试。

## 3. 验证和恢复

保存后重新打开 ChatGPT。保持系统代理开启、TUN 关闭，在之前出问题的模式下新建对话，发一条消息，看看能否直接收到回复。

要恢复原设置，删掉新增的 `respect_system_proxy` 一行，或把它改回原值，再完全退出并重开客户端。

按 [OpenAI 官方说明](https://learn.chatgpt.com/zh-Hans/docs/enterprise/managed-configuration#use-the-system-proxy-for-native-client-requests)，这是默认关闭的实验选项，只影响 Codex 运行时自身的网络请求，不保证桌面版的所有流量都走代理。
