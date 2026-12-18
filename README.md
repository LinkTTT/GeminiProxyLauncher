# Gemini Proxy Launcher

让 Gemini Windows 桌面版在冷启动时读取已有的 Windows 系统代理。适用于浏览器授权成功、桌面端却超时，开启 TUN 后才能登录的情况。

**单机验证范围为 Google Gemini for Windows 1.28.1。** 这是非官方工具，依赖内部实验开关，其他版本可能无效。只处理桌面版，不适用于 Gemini CLI、网页版或 Antigravity。

[排查文章](docs/article.md) · [发布短文](docs/tweet.md) · [MIT 许可](LICENSE)

## 三步使用

1. 确认 Windows 系统代理可用。先运行过一次原版 Gemini，然后从托盘完全退出。工具不会安装代理、选择节点、设置端口或操作 TUN。
2. 从 GitHub 的 **Code → Download ZIP** 下载并解压到固定目录。检查脚本后双击 `Install.cmd`，它只在桌面创建 **Gemini Proxy Launcher** 快捷方式。保留解压目录。
3. 以后从这个快捷方式启动。Gemini 已运行时只唤起应用。若要重新加载开关，请先退出托盘进程。

需要 Windows PowerShell 5.1、允许执行本地脚本的策略，以及默认安装位置 `%LOCALAPPDATA%\Google\Gemini\Gemini.exe`。若系统拦截下载的脚本，请先检查来源和代码，按本机策略处理。无需管理员权限。使用原版快捷方式或开机自启会跳过检查。

## 先检查，再决定是否启用

在项目目录打开 PowerShell，按需单独执行。

| 操作 | 命令 |
| --- | --- |
| 只读检查，输出需要改动的文件数 | `powershell.exe -NoProfile -File .\Launch.ps1 -Action Check` |
| 直接启动，无需创建快捷方式 | `powershell.exe -NoProfile -File .\Launch.ps1` |
| 完全退出后恢复最初备份的开关 | `powershell.exe -NoProfile -File .\Launch.ps1 -Action Restore` |
| 在临时目录运行模拟测试 | `powershell.exe -NoProfile -File .\tests\Test.ps1` |

检查显示 0 只表示当前磁盘上的开关已经开启。要验证登录，请查看 `%LOCALAPPDATA%\Google\Gemini\logs\gemini.log` 最新一次启动的记录，依次搜索 `Enabling proxy resolver`、`Proxy type resolved`、`HandleAuthStatus` 和 `Hidden cookie exchange committed landing URL`。确认账号状态为 `OK`，并在客户端核对登录状态。单看令牌刷新成功无法判断整个流程是否完成。

## 改动和回退

程序读取 `%APPDATA%\gemini\flags`，只处理下表中已存在的布尔值。**同一 Windows 用户下的所有数字命名账号文件都会检查。**

| 文件 | 设为 true 的字段 |
| --- | --- |
| default.json | `flags["45927467"]` 和 `signedOutProxyResolver` |
| 数字账号名.json | `flags["45927467"]` |

首次需要写入某个文件时，工具将该文件原有的目标布尔值保存在 `%LOCALAPPDATA%\GeminiProxyLauncher\original-flags`。备份文件名可能包含账号 ID，勿公开。不会备份完整配置，也不会读取凭证文件。旧版手工改动前的值无法从新备份推断。

脚本先校验所有候选文件，逐个使用同目录临时文件替换并复读。字段缺失、重复或类型不符会停止。多个文件之间没有事务保证，遇到写入错误请退出客户端并重新检查。同步可能再次关闭开关，下次冷启动时会重新检查。工具不常驻、不锁文件、不修改客户端程序。

卸载时先完全退出 Gemini，运行 Restore，再删除桌面快捷方式和解压目录。确认不再需要回退后，可移除上述 original-flags 目录。恢复只涉及仍存在且有备份的配置文件，保留其他字段。

## 实测边界

原型在一台 Windows 电脑上通过快捷方式冷启动，系统代理为固定 HTTP 代理，关闭代理客户端的 TUN 后，已保存账号刷新令牌并完成登录 Cookie 交换。公开版另做了模拟回写、恢复、异常输入测试和本机配置只读检查。尚未验证全新账号、PAC、企业代理认证或其他客户端版本。

报告问题时请提供版本、失败阶段和脱敏错误码。不要上传整个日志、配置、账号 ID、Cookie、授权码或令牌。
