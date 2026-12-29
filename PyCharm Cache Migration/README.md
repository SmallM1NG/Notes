# PyCharm：迁移缓存和日志目录

在 Windows 上，PyCharm 默认把缓存和索引放在 `%LOCALAPPDATA%\JetBrains` 下对应版本的[系统目录](https://www.jetbrains.com/help/pycharm/directories-used-by-the-ide-to-store-settings-caches-plugins-and-logs.html#system-directory)里。这里还存着本地历史记录，光改路径不会把它们一起迁过去。

## 1. 找到原目录

在 PyCharm 里打开「帮助 → 诊断工具 → 特殊文件和文件夹」（`Help → Diagnostic Tools → Special Files and Folders`），记下系统目录（`System`）的完整路径。

在目标盘给当前版本新建一个空文件夹，不要让不同版本的 PyCharm 共用同一个缓存目录。

## 2. 修改缓存和日志路径

打开「帮助 → 编辑自定义属性」（`Help → Edit Custom Properties`）。如果提示创建 `idea.properties`，点「是」。找不到菜单时，按 `Ctrl + Shift + A` 搜索 `Edit Custom Properties`。

在文件末尾添加下面两行。如果已有同名配置，记下原值后直接修改：

```properties
idea.system.path=<新目录的完整路径>
idea.log.path=<新目录的完整路径>/log
```

把两处 `<新目录的完整路径>` 连同尖括号一起换成刚才新建的文件夹路径。用正斜杠 `/` 分隔，路径里有空格也不用加引号。第二行末尾保留 `/log`。

## 3. 复制数据并验证

保存后完全退出 PyCharm，**先别重新打开**。把原系统目录里的全部内容复制到新目录，包括存放本地历史记录的 `LocalHistory` 文件夹。

重新打开 PyCharm，回到「特殊文件和文件夹」，确认系统目录指向新文件夹，日志目录指向它下面的 `log` 子目录。

右键单击以前改过的文件，选择「本地历史记录 → 显示历史记录」（`Local History → Show History`）。确认能看到迁移前的记录后，再退出 PyCharm，清理原来那个版本的系统目录。不要删除整个 `JetBrains` 文件夹。
