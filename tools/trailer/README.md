# Begins With a Road 展場預告片

## 播放與交接

展場使用 `build/trailer/final/Trailer.mp4`。繁中標題已燒入，不要同時載入 SRT。播放器設為循環單檔並關閉檔名提示。影片從城堡通往橋面的運鏡中間開始，結束後接續原始鏡頭的下一格。播放器切檔時仍可能有延遲。

- `build/trailer/raw/` 保存 Movie Maker 的 AVI、同名執行紀錄與 JSON。siege 是第一版，選用的是 siegeB。
- `build/trailer/edit/` 有逐格時間軸、ASS、SRT、音樂 score.wav、遊戲音效 game.wav、混音前 premix.wav、正規化後 mix.wav、FFmpeg 濾鏡與編碼紀錄。
- `build/trailer/review/` 有縮圖 thumbnail.jpg、總覽 contact.jpg、切點 cuts.jpg、連續幀 motion.jpg、逐檔資訊 takes.json、全片檢查 checks.json 與回歸紀錄。
- `tools/trailer/` 是製作來源。輸出檔案一律留在已由 .gitignore 排除的 build/trailer。工具目錄與產物目錄各自有 .gdignore。攝影腳本只在 stage 內執行，不需要修改主專案或掛到正式場景。
- `stage/` 是本次遊戲資源的隔離副本。`profile/` 是拍攝帳戶。重剪不需要這兩個目錄。

## 重剪

在專案根目錄執行 PowerShell。本機 Python 指向可用的實體執行檔，需 NumPy，已安裝的 FFmpeg 9.1 含 libass、libx264 與 AAC。其他機器可自設 GODOT、FFMPEG 和 FFPROBE 環境變數。英文字標使用本機 Georgia，中文字幕使用 assets/fonts/NotoSansTC-Medium.ttf。

```powershell
$py = "$HOME\AppData\Local\Python\pythoncore-3.14-64\python.exe"
& $py tools/trailer/score.py
& $py tools/trailer/edit.py
& $py tools/trailer/verify.py
```

- 修改 `tools/trailer/copy.csv` 的秒數、樣式與文字後，只跑 `& $py tools/trailer/edit.py titles render`。Line 是下方字幕，Sky 是左上方字幕。最後三列保留給 Small、Large、Call。若直接修改輸出資料夾的 titles.ass，只跑 render 可保留手動樣式。SRT 是另存的純文字交接版。
- 修改 `tools/trailer/timeline.csv` 的素材、起訖格、遊戲音量或轉場後，跑 edit.py 和 verify.py。每秒 60 格，從 0 起算，包含 in_frame，不含 out_frame。cut 為硬切，flash 為前後各十格白色淡化。每個鏡頭可獨立修剪，字幕時間採整片絕對秒數。若改總長，請一併調整字幕、配樂段落及結尾字標遮罩時序。保留 home 的首尾相鄰格即可維持循環。
- 修改 score.py 後重建配樂，或直接換成雙聲道 score.wav，再跑 `& $py tools/trailer/edit.py audio render`。音檔會統一解碼為 48 kHz，短配樂會重複，長配樂會裁掉尾端。若自行完成混音，以等長的 mix.wav 取代後只跑 render。
- 所有重剪都從 AVI 解碼，僅壓製一次最終影片。edit.py 會更新輸出和中間檔，保留原始拍攝檔。新輸出請重新跑 verify.py 並檢視圖表。

## 重拍

需具備已完成 Godot 4.7.2 匯入的遊戲專案，以及符合本機的 bin 原生擴充。拍攝用的原始設定已保存在 stage。只有在準備從目前工作樹重新建立副本時才執行 setup。setup 以複製方式更新同名檔案，不刪舊資源。若遊戲有刪檔或重新命名，先為舊 stage 另取名稱以使用全新副本。

```powershell
$env:GODOT = 'C:\tools\Godot.exe'
& $py tools/trailer/capture.py setup
& $py tools/trailer/capture.py lookroad
& $py tools/trailer/capture.py siege siegeC
```

上例只補拍最後一波。將 timeline.csv 的 siegeB 改成 siegeC，再重剪即可。可用場景代號有 home、road、charge、dawn、fork、army、siege。全新空白 raw 目錄可用 `& $py tools/trailer/capture.py all` 依序拍七段。已有同名 AVI 會停止，避免覆蓋。拍攝時避免操作渲染視窗。命令、種子與 Frontier 雜湊會隨片保存。若翻譯或配方更名，需同步檢查 shoot.gd 的卡名，確認日誌無 REJECT、腳本錯誤或入口失敗。

攝影依據 [Godot 4.7 Movie Maker 說明](https://docs.godotengine.org/en/4.7/tutorials/animation/creating_movies.html) 和本機 CLI 試錄。Movie Maker 固定影格步長，實際寫檔時間長於影片時長。視窗尺寸在隔離副本設為 1920×1080。場景合法性與聲音來源見同目錄 QA.md。

