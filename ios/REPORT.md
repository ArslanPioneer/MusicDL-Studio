# 兼容性与性能记录

公开发布仓库 main 根目录仅 README.md。没有 musicdl-app/core、web、android、windows、tools 及锁文件。下表基线来自需求，Windows 0.5.2、Android 手机 0.5.1、车机与 TV 0.5.2 均未独立核实。需要以上目录才能核对性能改动和功能等价性。

|Windows / Android 需求基线|iOS 源码状态，待编译验证|
|---|---|
|五平台、聚合、单平台、完整和快速搜索|本地文件名检索和历史，五个平台外链。缺少授权 API 和应用内在线搜索|
|封面、歌曲信息、音质|嵌入封面、文件名和扩展名。未实现码率、音质选择|
|在线播放、批量下载、任务、速度、缓存|平台在线服务未接入。已实现授权 HTTPS 直链前台批量下载、进度、采样速度、取消和重试。尚缺平台音源解析、180 秒搜索缓存、搜索请求去重与取消、预读及缓存容量设置|
|本地库、收藏、歌单、最近、歌词|文件导入导出和删除，持久化列表，LRC 时间同步，队列及循环随机。FLAC、AAC、MP3、M4A 实际兼容性由系统解码器和封装决定|
|播放和外观|迷你播放器、上滑展开、系统下拉关闭、浅深色、系统主题、横竖屏和 iPad 目标。尚缺设备布局验收|
|更新|独立清单查询，无自安装|

后台音频使用 playback 会话与 audio 后台模式。系统 Now Playing 和远程命令承担锁屏、控制中心和耳机控制。AirPlay 使用系统选择器。来电恢复取决于系统 shouldResume。灵动岛由支持机型的系统媒体界面决定，未添加 Live Activity。CarPlay 独立界面需要 Apple 批准音频类 entitlement、匹配签名及 CarPlay 模板场景，当前未集成。

## Python

依据 PyPI musicdl 2.14.2 的 requires_dist，以下为直接依赖静态评估。未做传递依赖审计、交叉编译或运行验证。CPython 3.13+ 可按 PEP 730 嵌入，需要设备及模拟器切片、打包标准库、把二进制扩展转为签名 framework、隔离解释器并在后台串行调用。不能直接把桌面 wheel 环境复制到沙盒。未完成整核移植，不提供替代服务器。

|直接依赖|判断|
|---|---|
|click、prettytable、rich、tabulate、prompt-toolkit|终端交互需迁移至 SwiftUI，尤其是 TTY 输入|
|json-repair、emoji、bleach、beautifulsoup4、typing-extensions、filetype、puremagic|纯 Python 候选，检查资源打包和版本标记|
|requests、websocket-client、ytmusicapi、m3u8|需测试 TLS、证书、网络权限及平台授权，URLSession 用于更新和授权直链下载|
|fake-useragent、aigpy、pathvalidate、platformdirs|检查资源、传递依赖、沙盒路径及进程假设|
|mutagen、tinytag|本地标签候选，AVFoundation 目前仅读封面|
|pycryptodomex、pycryptodome、cryptography|原生扩展及加密库需要分别验证 iOS 构建和签名|
|orjson、brotli、lxml、curl-cffi|Rust 或 C 扩展，需各架构构建及链接验证。Foundation JSON 仅覆盖应用自身数据|
|av|依赖 FFmpeg，AVPlayer 覆盖本地播放，不含转码|
|nodejs-wheel|桌面子进程方案不可直接使用，JavaScriptCore 不提供 Node API|
|pywidevine|不启用受保护内容提取，受保护播放需平台批准的官方 SDK 与许可|

## 性能

无 macOS Runner 或设备测试结果。冷启动 <2 s、首批搜索 <1.5 s、缓存 <100 ms、在线起播 <2 s、本地起播 <300 ms 均无实测值。UI 测试包含 XCTApplicationLaunchMetric。播放器日志采样间隔 250 ms，首次时间推进仅供排查，不能用于首帧验收。在线解析未实现。直链下载记录从调度到验证入库的时长。验收时应在指定真机 Release 配置按冷暖状态分别测量至少 20 次，记录设备、系统、网络、样本量、中位数和 P95。首帧需独立音频输出测量。

## 第二轮验证

已核对 CharlesPikachu/musicdl 提交 dca2f0967e46a8faf8d279737535471102d74ca3 与 PyPI 2.14.2 wheel。两者选定的 10 个文件顶层导入清单一致，见 ios/core-imports.json。sources/__init__.py 同时导入多个平台，单独导入五个平台仍会触发包初始化。网易云直接引用 cryptography，酷我直接引用 bs4，共用 base 引用 fake_useragent。此项检查不涵盖动态导入、条件分支或原生库运行。上游 PolyForm Noncommercial 1.0.0 许可需在集成及分发前核对。

Debian x86_64 Swift 6.0.3 编译运行 Shared.swift 和 Scripts/main.swift，12 项断言通过。应用 Swift 源码通过 swiftc -parse，未执行 Apple SDK 类型检查、真机网络下载或性能测量。工作流 YAML 解析及 bash -n 通过。GitHub API 返回 401，尚无 Actions 运行记录。
