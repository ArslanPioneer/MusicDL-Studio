# 兼容性与性能记录

公开发布仓库 main 根目录仅 README.md。没有 musicdl-app/core、web、android、windows、tools 及锁文件。下表基线来自需求，Windows 0.5.2、Android 手机 0.5.1、车机与 TV 0.5.2 均未独立核实。需要以上目录才能核对性能改动和功能等价性。

|Windows / Android 需求基线|iOS 实现情况|
|---|---|
|五平台、聚合、单平台、完整和快速搜索|本地文件名检索和历史，五个平台外链。缺少授权 API 和应用内在线搜索|
|封面、歌曲信息、音质|嵌入封面、文件名和扩展名。未实现码率、音质选择|
|在线播放、批量下载、任务、速度、缓存|平台在线服务未接入。已实现授权 HTTPS 直链前台批量下载、进度、采样速度、取消和重试。尚缺平台音源解析、180 秒搜索缓存、搜索请求去重与取消、预读及缓存容量设置|
|本地库、收藏、歌单、最近、歌词|文件导入导出和删除，持久化列表，LRC 时间同步，队列及循环随机。FLAC、AAC、MP3、M4A 实际兼容性由系统解码器和封装决定|
|播放和外观|迷你播放器、上滑展开、系统下拉关闭、浅深色、系统主题、横竖屏和 iPad 目标。尚缺设备布局验收|
|更新|独立清单查询，无自安装|

后台音频使用 playback 会话与 audio 后台模式。系统 Now Playing 和远程命令承担锁屏、控制中心和耳机控制。AirPlay 使用系统选择器。来电恢复取决于系统 shouldResume。灵动岛由支持机型的系统媒体界面决定，未添加 Live Activity。CarPlay 独立界面需要 Apple 批准音频类 entitlement、匹配签名及 CarPlay 模板场景，当前未集成。

## Python

依据 PyPI musicdl 2.14.2 的 requires_dist，以下为直接依赖静态评估。构建 61 从固定哈希的 BeeWare 3.13-b20 引入双平台二进制，加载固定 wheel 内的原版 data.py、hosts.py 和 pathvalidate。用命名空间包避开桌面端的全量初始化，未分发上游设备凭据。其余依赖未完成交叉编译或运行验证。CPython 3.13+ 可按 PEP 730 嵌入，需要设备及模拟器切片、打包标准库、把二进制扩展转为签名 framework、隔离解释器并在后台串行调用。不能直接把桌面 wheel 环境复制到沙盒。未完成整核移植，不提供替代服务器。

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

缺少真机数据。真机冷启动 <2 s、首批搜索 <1.5 s、缓存 <100 ms、在线起播 <2 s、本地起播 <300 ms 均无实测值。UI 测试包含 XCTApplicationLaunchMetric。播放器日志采样间隔 250 ms，首次时间推进仅供排查，不能用于首帧验收。在线解析未实现。直链下载记录从调度到验证入库的时长。验收时应在指定真机 Release 配置按冷暖状态分别测量至少 20 次，记录设备、系统、网络、样本量、中位数和 P95。首帧需独立音频输出测量。

## 第二轮验证

已核对 CharlesPikachu/musicdl 提交 dca2f0967e46a8faf8d279737535471102d74ca3 与 PyPI 2.14.2 wheel。两者选定的 10 个文件顶层导入清单一致，见 ios/core-imports.json。sources/__init__.py 同时导入多个平台，单独导入五个平台仍会触发包初始化。网易云直接引用 cryptography，酷我直接引用 bs4，共用 base 引用 fake_useragent。此项检查不涵盖动态导入、条件分支或原生库运行。上游 PolyForm Noncommercial 1.0.0 许可需在集成及分发前核对。

Debian x86_64 Swift 6.0.3 编译运行 Shared.swift 和 Scripts/main.swift，12 项断言通过。应用 Swift 源码通过 swiftc -parse。工作流 YAML 解析及 bash -n 通过。现已恢复 GitHub 权限。

## macOS 云端验证

[GitHub Actions 53146230854](https://github.com/ArslanPioneer/MusicDL-Studio/actions/runs/53146230854) 在 macos-15、Xcode 26.3、iPhone 16 Pro 模拟器 iOS 18.5 运行提交 42f26a8。首轮工程解析错误已通过字符串序列化修复。歌词单元测试、首页导入按钮测试和启动测量共 3 项，失败 0 项。未覆盖真实网络下载、真机音频、耳机和中断。

XCTApplicationLaunchMetric 的 5 次模拟器 Debug 启动耗时为 3.265、2.733、2.837、3.230、2.290 秒，平均 2.871 秒，中位数 2.837 秒。全部超过 2 秒目标。模拟器受宿主负载影响，不能据此判断真机冷启动是否达标。

[下载构建附件](https://github.com/ArslanPioneer/MusicDL-Studio/actions/runs/53146230854/artifacts/18404278268)（需登录，受 GitHub 保留期限限制）。Actions 记录显示模拟器测试及 arm64 无签名归档成功，附件 8,538,449 字节，服务端 SHA-256 为 d2c5037cd48cdedd126e5536b25db0d43d0af93fb761ebce33493c8a2c216997。云环境下载重定向返回 403，未做本地解压验证。无签名包不能直接安装到 iPhone。

## 构建 61 内嵌运行时实测

[Actions 53159054995](https://github.com/ArslanPioneer/MusicDL-Studio/actions/runs/53159054995) 的 e706f64 在 iOS 18.5、iPhone 16 Pro 模拟器上通过 4 项测试。Swift → C → CPython 3.13.18 导入 musicdl 2.14.2，使用上游 SongInfo 和 hosts 完成中文歌单筛选及五平台域名识别的测试，共 0.927 秒（含初始化）。此测试没有发出平台 API 请求。设备归档和 IPA 校验成功。IPA SHA-256 为 0cf8142ecda3863eb1fa4e2ff145f3213eaf4990a887cd4b51bcefaac876ff4b。

XCTApplicationLaunchMetric 五次结果为 3.881、2.390、2.429、2.353、2.039 秒，平均 2.618 秒，未达 2 秒目标。未在真机验证签名、启动、流播放或下载。新包不包含平台客户端、DRM 设备文件或 Python 测试证书。五个平台的官网链接不提供应用内曲库检索。

[Intel 模拟器复测 53159506866](https://github.com/ArslanPioneer/MusicDL-Studio/actions/runs/53159506866) 也通过 Python 调用及 XCTest。两次提交的区别仅为 runner 选择。
