# Visual Studio Code：迁移扩展安装目录

在 Windows 上，可以用环境变量 `VSCODE_EXTENSIONS` 更改 VS Code 的[扩展安装位置](https://code.visualstudio.com/docs/configure/extensions/extension-marketplace#_where-are-extensions-installed)，不用重装编辑器。这个变量只指定安装位置，已经装好的扩展需要手动复制。

## 1. 复制原有扩展

在 VS Code 里按 `Ctrl + Shift + P`，运行 `Extensions: Open Extensions Folder`，打开当前的扩展目录。默认位置是 `%USERPROFILE%\.vscode\extensions`，别和项目里的 `.vscode` 文件夹弄混。

完全退出 VS Code，在目标盘新建一个当前账户可读写的空文件夹。把原目录里的所有文件和文件夹都复制进去，包括 `extensions.json`。**不要多套一层 `extensions`，也先别删原目录。**

## 2. 设置用户环境变量

在开始菜单搜索并打开「编辑账户的环境变量」，在「用户变量」里点「新建」。变量名填 `VSCODE_EXTENSIONS`，变量值填新文件夹的完整路径，不加引号。

如果已有同名变量，记下原值后直接编辑。点「确定」保存。

## 3. 验证和恢复

从开始菜单重新打开 VS Code，再运行一次 `Extensions: Open Extensions Folder`，看打开的是不是新目录。如果还是旧目录，注销 Windows 账户后重新登录再试。

确认路径正确、原有扩展和语言包都能正常使用后，再清理旧的扩展目录。不要删除整个 `%USERPROFILE%\.vscode` 文件夹。

要恢复原设置，先完全退出 VS Code。如果旧目录已清理，或想保留迁移后新装的扩展，先把新目录里的内容复制回原位置。然后删除新增的 `VSCODE_EXTENSIONS`，或把它改回原值，再重新打开 VS Code。
