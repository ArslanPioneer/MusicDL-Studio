# MusicDL Studio

Android 手機、Windows、Android 車機與 Android TV 的獨立安裝包及線上更新。四個版本都內建 musicdl，可在裝置上執行，無需另外安裝 Python 或連接電腦。

## 下載最新版

| 裝置 | 安裝檔 | 系統需求 |
| --- | --- | --- |
| Android 手機 | [手機版 APK](https://github.com/ArslanPioneer/MusicDL-Studio/releases/latest/download/MusicDL-Studio-Mobile.apk) | Android 8 以上、64 位、系統 WebView |
| Windows | [Windows x64 安裝程式](https://github.com/ArslanPioneer/MusicDL-Studio/releases/latest/download/MusicDL-Studio-Windows-x64.exe) | Windows 10 或 11 x64、WebView2 |
| Android 車機 | [車機版 APK](https://github.com/ArslanPioneer/MusicDL-Studio/releases/latest/download/MusicDL-Studio-Car.apk) | Android 8 以上、64 位、支援安裝 APK |
| Android TV 或電視盒 | [電視版 APK](https://github.com/ArslanPioneer/MusicDL-Studio/releases/latest/download/MusicDL-Studio-TV.apk) | Android 8 以上、64 位、支援安裝 APK |

[查看版本說明及 SHA-256](https://github.com/ArslanPioneer/MusicDL-Studio/releases/latest)

Android 需要系統 WebView，支援 arm64-v8a 和 x86_64。手機、車機和電視版使用相同套件識別碼，請擇一安裝。設備廠商可能限制第三方安裝。請停妥車輛後再操作。

## 搜尋與播放

Windows、車機和電視已更新至 v0.5.2。手機版維持 v0.5.1。每個版本都保留 musicdl 2.14.2 的 57 個音源。

- 網易雲、QQ 音樂、酷狗、酷我及咪咕預設快速搜尋，先列出目錄，點播或下載再解析。標示「點播時解析」的歌曲尚未確認可用性。關閉「快速搜尋」或勾選「僅可播放」可恢復完整搜尋。
- 支援部分音訊格式的漸進播放。「設定與關於」可管理播放快取、選擇完整下載後播放，及設定同曲多格式的播放和下載偏好。快取預設 256 MB，可選 128 或 512 MB。清除快取不會刪除曲庫。
- 電視版使用上下鍵移動設定焦點，在選項上按左右鍵或確定鍵即可切換。

## 手機版操作

- 點底部播放器或向上滑動可展開播放頁，向下滑動封面可收起。切換「封面」「歌詞」「播放佇列」查看歌曲資訊。音檔沒有內嵌封面時會顯示預設圖案。可貼上 LRC 歌詞，點選有時間標記的歌詞即可跳轉。
- 在「曲庫」點歌曲旁的「⋯」加入歌單、匯出音檔或刪除。歌單可重新命名或刪除，移除歌單內的歌曲會保留曲庫音檔。直接從曲庫刪除則會移除音檔。
- 設定裡可選深色、淺色或跟隨系統。背景播放及鎖屏媒體控制會受系統省電政策及裝置設定影響。
- 手機 v0.2.2 請下載手機 APK 直接覆蓋升級，避免先解除安裝而遺失曲庫。

## 線上更新

第一次請手動安裝，舊版請直接覆蓋以保留資料。手機版從 v0.5.0 起，其他版本從 v0.4.1 起，在「設定與關於 → 軟體更新」按「檢查更新」即可，無需輸入網址或登入 GitHub。可選擇在啟動時每日檢查一次。系統依已安裝的版本下載對應的檔案，驗證更新清單簽章及安裝包完整性後，由你確認安裝。無需另行下載 JSON 清單。

## 使用說明

個人非商業測試版。Windows 安裝器未做 Authenticode 簽章，Android 沿用測試簽章。搜尋和播放可能向音源及第三方服務傳送關鍵字、曲目資訊或音訊請求。實際可用性取決於音源、地區及帳戶權限。請僅播放和下載有權使用的內容。

內含 [musicdl](https://github.com/CharlesPikachu/musicdl) © 2018–2026 CharlesPikachu，依 [PolyForm Noncommercial 1.0.0](https://polyformproject.org/licenses/noncommercial/1.0.0/) 授權。詳見應用內的「授權與致謝」。
