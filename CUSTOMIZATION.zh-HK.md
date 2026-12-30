# Aerial v2.39 — 正體中文／粵語 + 原生 HOME 定製版

分支：`feature/tvos-hant-nativehome-v2.39`。以 [上游 Aerial v2.39](https://github.com/pengchujin/aerial-tv/releases/tag/v2.39) 為基礎；舊版 v1.48 分支保留原狀作回退。

## 自動語言識別

CI 編譯前用 OpenCC 產生完整 Android 字串資源：
- `zh-CN`、`zh-Hans` → 上游簡體中文；
- `zh-HK`、`zh-MO`、`zh-Hant-HK` → 香港／澳門正體中文，主要介面使用部分粵語措辭；
- `yue`、`yue-Hant`、`yue-Hant-HK` → 粵語正體中文；
- `zh-TW`、`zh-Hant-TW` → 台灣正體中文；
- `zh-Hant` → 一般正體中文；
- 其他系統語言 → 上游字串資源與 Android 預設回退。

手機 QR 網頁自動按**手機瀏覽器**語言選擇，支援香港、澳門、台灣及正體中文；如手動選過語言，儲存的選擇優先。可用 `?lang=zh-HK` 測試香港繁體。手機語言不由電視強行覆蓋。

CI：`pip install opencc-python-reimplemented==0.1.7` 及 `python3 tools/generate_hant.py`。翻譯生成不會自動提交至 Repo。

## 原生 HOME 模式，毋須無障礙服務

使用 **standard APK**（包含 `ACTION_MAIN` + `CATEGORY_HOME` + `CATEGORY_DEFAULT`）。舊版及新版 Aerial 同一包名 `app.orchard.tv`，必須使用相同簽章先可以覆蓋安裝。

Windows **PowerShell**（不是 CMD）執行：

```powershell
.\tools\NativeHome-Aerial.ps1 -Mode Inspect
.\tools\NativeHome-Aerial.ps1 -Mode SetNativeHome
```

上述設定 Android HOME Role 和 Preferred Activity，不會自動啟用無障礙服務。若系統仍導向 LauncherX，**只在已有可用的 ADB 回退方式、並由使用者主動選擇**的情況下試：

```powershell
.\tools\NativeHome-Aerial.ps1 -Mode SetNativeHome -DisableLauncherX
```

如果 ADB 走 Wi-Fi，腳本預設阻止停用 LauncherX，因為連線可能因系統變動而中斷。已驗證可以回復時才額外加 `-AllowWirelessAdb`。腳本會先在 Windows 桌面備份 HOME Role、Preferred Activities 和被停用套件；**絕不停用 `com.google.android.tungsten.setupwraith`**，也不授權 `WRITE_SECURE_SETTINGS`、不寫 Accessibility 清單。

如要回復原生 Google TV：

```powershell
.\tools\NativeHome-Aerial.ps1 -Mode RestoreGoogleTV
```

緊急恢復 LauncherX：`adb shell pm enable --user 0 com.google.android.apps.tv.launcherx`。若 ADB 已失效，命令不能保證回復；未確認可靠回退方式前不應停用 LauncherX。

**成功設為 Role Holder 不代表實體 HOME 鍵已生效。** 檢查 `resolve-activity` 以及實體遙控器 HOME、冷啟動、待機／喚醒、HDMI-CEC 和系統設定。MOKA R6G／RTD6748／Android 11 需要真機實測。現有 Home Guard 原始碼保留供上游兼容，但此部署流程**不使用它**。

## 建置及已知限制

GitHub Actions：`.github/workflows/aerial-custom-android9-14.yml`；目標 Android 9／11／14 模擬器和 APK。使用四個 `AERIAL_*` Secrets 保存固定簽章；沒有 Secrets 時產出的 PREVIEW DebugKey 不保證可原位更新。

定製版停用上游 App 內更新檢查與安裝，避免不同簽章官方 APK 覆蓋。原本 v1.48 的手機定製／UI 細節未保證逐行移植到 v2.39；大型上游改版需要額外回歸測試。HDMI 裝置名稱推測保留舊版 Apple TV、PlayStation 等規則。
