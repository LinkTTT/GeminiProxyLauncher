不开 TUN，Gemini Windows 桌面版也能走系统代理登录了！

翻客户端代码时，我发现它内置了系统代理解析功能，但我这台机器上的开关是关着的。打开后实测，1.28.1 冷启动约 4 秒就恢复了登录。

云端同步会重置开关，我把自动开启它的启动器开源了 👇
https://github.com/LinkTTT/GeminiProxyLauncher
