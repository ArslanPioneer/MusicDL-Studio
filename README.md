# MusicDL Studio

Windows、Android 車機與 Android TV 的獨立安裝包及線上更新。三個版本都內建 musicdl，可在裝置上執行，無需另外安裝 Python 或連接電腦。

## 下載最新版

| 裝置 | 安裝檔 | 系統需求 |
| --- | --- | --- |
| Windows | [Windows x64 安裝程式](https://github.com/ArslanPioneer/MusicDL-Studio/releases/latest/download/MusicDL-Studio-Windows-x64.exe) | Windows 10 或 11 x64、WebView2 |
| Android 車機 | [車機版 APK](https://github.com/ArslanPioneer/MusicDL-Studio/releases/latest/download/MusicDL-Studio-Car.apk) | Android 8 以上、64 位、支援安裝 APK |
| Android TV 或電視盒 | [電視版 APK](https://github.com/ArslanPioneer/MusicDL-Studio/releases/latest/download/MusicDL-Studio-TV.apk) | Android 8 以上、64 位、支援安裝 APK |

[查看版本說明及 SHA-256](https://github.com/ArslanPioneer/MusicDL-Studio/releases/latest)

Android 需要系統 WebView，支援 arm64-v8a 和 x86_64。車機版和電視版使用相同套件識別碼，請擇一安裝。設備廠商可能限制第三方安裝。請停妥車輛後再操作。

## 線上更新

第一次請手動安裝，舊版請直接覆蓋以保留資料。從 v0.4.1 起，在「設定與關於 → 軟體更新」按「檢查更新」即可，無需輸入網址或登入 GitHub。可選擇在啟動時每日檢查一次。系統依已安裝的版本下載對應的檔案，驗證更新清單簽章及安裝包完整性後，由你確認安裝。無需另行下載 JSON 清單。

## 使用說明

個人非商業測試版。Windows 安裝器未做 Authenticode 簽章，Android 沿用測試簽章。搜尋和播放可能向音源及第三方服務傳送關鍵字、曲目資訊或音訊請求。實際可用性取決於音源、地區及帳戶權限。請僅播放和下載有權使用的內容。

內含 [musicdl](https://github.com/CharlesPikachu/musicdl) © 2018–2026 CharlesPikachu，依 [PolyForm Noncommercial 1.0.0](https://polyformproject.org/licenses/noncommercial/1.0.0/) 授權。詳見應用內的「授權與致謝」。
