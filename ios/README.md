# MusicDL Studio iOS 0.6.0 开发版

本次从空工作区独立建立 iOS 17+ 工程。内置 BeeWare CPython 3.13 运行时、pathvalidate 3.3.1 和 musicdl 2.14.2 的歌曲数据及域名模块。尚未集成上游五平台网络客户端。Xcode 26.3 已通过模拟器测试与 arm64 无签名归档，尚未正式发布。默认 Bundle ID 为 com.arslanpioneer.MusicDLStudio，构建号 61，签名前确认可用性。运行 python3 ios/Scripts/project.py 可重建工程，会覆盖项目配置。

## 使用

在「搜索」中粘贴自己有权播放和下载的 HTTPS 音频直链，或导入 UTF-8 M3U 歌单（每行一条直链，可在前一行用 #EXTINF 标记歌曲名）。可按歌名筛选、在线播放和下载，在下载页查看进度。仅支持路径以常见音频扩展名结尾的链接。不支持 HLS 分片或网页提取。歌单存放在 Documents，请勿导入含长期凭据的链接。五平台域名由上游 hosts 识别，平台页面仅跳转官网。


在 macOS 仓库根目录先运行 `bash ios/Scripts/python.sh`，下载和验证本地依赖。用 Xcode 16 或更新版本打开 ios/MusicDLStudio.xcodeproj，选择 MusicDLStudio 和 iPhone 模拟器，使用 Product → Test，再 Run。真机调试在 Signing & Capabilities 选择自己的 Team、唯一标识和自动签名，连接设备并开启开发者模式。无签名设备包不能直接安装。

首页导入本人有权使用的音频及同名 UTF-8 .lrc，重名文件跳过。也可通过文件 App 放进应用 Documents。歌曲菜单提供分享导出、歌单操作和删除。文件名作为歌曲标识，删除音频不会删除歌词。歌词在选曲时加载。外部搜索链接取决于网站当前路由，未验证可用性。

## 构建与签名

在仓库启用 Actions，ios-dev-060 分支提交 iOS 变更将自动触发无签名构建。公开仓库的日志和产物可能被其他用户读取，从默认分支手动运行 iOS build，或运行 iOS private packaging。后者也接受 ios-v* 标签，调用同一测试和归档任务。下载 Studio-0.6.0 获取日志、测试结果、模拟器包、未签名设备包和归档。失败查看作业日志及已生成的附件。首次运行需联网。工程无第三方 Swift 依赖。pip 下载固定 wheel 并核对 SHA-256、元数据和静态导入清单。

可选签名需 Apple Developer Program、已注册 App ID、Apple Distribution 证书和配套描述文件。为 ios-signing 环境设置审批和允许的受保护分支及标签。设置仓库变量 IOS_SIGN=true 和以下环境 Secrets。禁止提交到 Git。

|名称|内容|
|---|---|
|IOS_P12|含私钥的 p12 的 Base64|
|IOS_PASSWORD|p12 密码|
|IOS_PROFILE|匹配标识及证书的 mobileprovision 的 Base64|
|IOS_TEAM|Team ID|
|IOS_EXPORT|Xcode 导出的 ExportOptions.plist 的 Base64，手动签名，provisioningProfiles 映射应用标识到描述文件名，destination 设 export|

注册设备分发使用 release-testing 导出，通过 Apple Configurator 安装。TestFlight 需补齐应用图标、隐私及合规资料、App Store Connect 记录、唯一构建号和 app-store-connect 描述文件与导出配置。获得发布授权后再用 Transporter 上传，等待处理及必要的外测审核。工作流不会上传到 Apple 或创建 GitHub Release。

更新检查约定使用 ArslanPioneer/MusicDL-Studio 的 ios-channel Release 附件 ios.json，字段 version 为无 v 的数字版本字符串，notes 为说明字符串。此清单尚未发布。应用只显示信息，升级由原分发渠道完成。不得把安装包链接当成自动安装接口。

见 [兼容性及性能报告](REPORT.md)。

## 授权文件下载

下载页粘贴有权下载的 HTTPS 直链，每行一条，路径以 mp3、flac、m4a、aac、wav、caf 或 aiff 扩展名结尾。最多同时执行三个任务。服务器未返回长度时显示不定进度。下载完成后由 AVFoundation 验证音轨，再保存到 Documents。不会覆盖同名文件。任务仅在本次运行中维护，无后台续传。仅使用可信链接，避免粘贴长期凭据。此功能不解析音乐平台网页。

跨平台检查可执行 `swiftc ios/MusicDLStudio/Shared.swift ios/Scripts/main.swift -o /tmp/musicdl-check && /tmp/musicdl-check`。上游源码可执行 `python3 ios/Scripts/audit.py 上游仓库根目录`，输出与 ios/core-imports.json 对照。
为避免公开仓库暴露签名产物，签名作业仅在私有仓库启用。也可下载工程在本机 Xcode 签名。

## 未签名 IPA

在 ios-dev-060 分支推送 iOS 改动后，打开成功的 iOS build 运行页面，下载 MusicDL-Studio-iOS-v0.6.0-unsigned 附件。解压外层 ZIP 一次即可得到 IPA 和 SHA-256 文件。Windows 可运行 `Get-FileHash .\MusicDL-Studio-iOS-v0.6.0-unsigned.ipa -Algorithm SHA256` 并与工作流中输出的摘要比较。

IPA 来自真机归档，必须在本地用自己的 Apple 开发签名和有效描述文件签名后才可安装。个人免费签名通常需每 7 天刷新。使用第三方签名工具前请评估账号风险。不要将 Apple 账户密码上传至 GitHub 或交给他人。模拟器、设备 APP、XCArchive 和日志在 Studio-0.6.0 附件中。

## 构建 62 搜索

输入歌名后点击「同时搜索五站」，将同一个关键词交给五家官方网站，切换标签查看各自页面。「只搜一个平台」仅加载选中网站。页面使用临时会话，部分地区可能重定向、要求登录或无法加载。没有抓取平台曲目或解析受限音频。

导入的 M3U 歌单按相同 EXTINF 标题合并，建议用「歌手 - 曲名」区分同名歌曲。选择具体的音频版本后在线播放或下载。格式和码率提示来自链接文件名，不保证实际编码参数。平台网页条目只提供官方链接。请为不同版本使用不同的文件名，避免下载目录中重名。较小歌单的查询结果在内存中保存最多 180 秒。
