# Chrome 與 itch.io 試玩版效能檢視

基準為 `experiment/routing-sandbox` 的 `cf30c5e`，使用 Godot 4.7.2 release、Compatibility、WebGL 2、單執行緒及 Web GDExtension。正式包使用遊戲的開場、主選單和原生導航。畫質維持 4× MSAA。

## 合併遠端 main 後的發行包

本地 Web 優化的 checkpoint 是 `d978de4`，合入的 `origin/main` 是 `86e5ba3`。目前的 `build/Begins-With-a-Road-itch.zip` 有 11 個檔案，共 42,670,325 bytes，SHA-256 為 `d88417eca38a064bced62e2567fff4701210d0ef83adc301b2895b8f64e94c5b`。PCK 為 54,587,400 bytes。打包工具已檢查 ZIP CRC，解壓出的檔案也逐一核對過本地發行目錄。下方「下載與開場」起的前後對照和雜湊，記錄的是合併前的實驗。

從最終 ZIP 解壓後，以 Chrome SwiftShader、512×288 畫布、獨立設定檔在跨站 sandbox iframe 載入，`crossOriginIsolated=false`。本機 HTTP 的單次冷啟動首幀為 3.81 秒、主選單可操作為 8.52 秒。診斷副本的主選單標記則為 24.01 秒，耗時受測試負載影響。兩組都用軟體渲染。實際 itch.io CDN 與硬體 GPU 仍待量測。

另一份診斷副本透過測試入口進入正式開場與 Frontier，使用正式放置、單位檢視及迫擊砲飛行與落地流程。下表記錄同一實例在各觀察區間內的 WebGL `linkProgram` 呼叫。時間區間涵蓋數幀與同時呈現的介面和戰鬥效果，統計僅能定位到操作區間。

| 玩家操作或畫面 | 新增連結呼叫 | 畫面及狀態 |
|---|---:|---|
| 第一次選取已放置的迫擊砲 | 2 | 選中塔，射程可見 |
| 第一枚砲彈飛行至落地後 | 3 | 一枚在途攻擊，觀察到正式落地爆炸 |
| 首次顯示道路外瞄準圈、再移到基地後方 | 0 | 道路外可施放，基地後方仍看得到圓環與中心點 |

初次合併時可在固定鏡頭重現城堡遮住瞄準點。修正後只讓施法指示穿透遮擋，並在開場預熱專用材質。兩次發行包試跑在主選單前分別計到 99 與 104 次連結呼叫。其餘合併回歸包含開場預熱、986 個資源的匯出相依、法術、塔攻擊、戰鬥特效與六塔展示 249 項。首次六塔測試留下原本寫死四格射程的失敗紀錄，修正後以正式弩箭範圍驗證縱向展示。匯出時沙箱阻止編輯器儲存使用者設定，發行包已另經 Chrome 載入。

原始紀錄留在 `.godot/test-results/web-merge-86e5ba3/`。其中 `driver-web.json` 是命令列診斷未進入測試流程的原始嘗試。最終包的 `verified/stock-web.json` 記錄正式入口，`verified/driver-pack-web.json` 記錄操作區間，`verified/outside.png` 與 `verified/behind.png` 是實際畫面。

## 下載與開場

下表採十進位 MB。gzip 以同一程式的 level 6 計算，可重做位元組比較。玩家實際等待時間還受 CDN、網速、WASM 編譯和顯示驅動影響。itch.io 會對未預壓的 PCK、WASM、JS 等檔案套用傳輸壓縮。[itch.io HTML5 上架與壓縮說明](https://itch.io/docs/creators/html5)

| 項目 | 原版 | 試玩版 |
| --- | ---: | ---: |
| 遊戲資源 PCK | 76.29 MB | 54.60 MB |
| PCK 以 gzip 傳輸 | 52.69 MB | 31.26 MB |
| 全部 11 個網站檔案各自 gzip 後加總 | 64.41 MB | 42.97 MB |
| 讀完 15 種正式兵種後，已載入的圖鑑高精度場景 | 12 / 12 | 0 / 12 |

原包同時裝入了 45 個 GLB 的 Godot 匯入副本，以及遊戲採用的烘焙模型。Web preset 現在逐檔排除這些來源和 9 個只供舊 Slice A 使用的 GPU 資源。後者的二進位相依仍指向其中 9 個 GLB，因此兩者在發行包中一起排除。此設定保留未來新加入的模型。來源與建模工具仍可在專案內使用。依檔案路徑和 UID 檢查了 990 個資源，沒有保留資源指向這 54 項排除檔。[Web preset](../export_presets.cfg) · [相依檢查](../tests/editor/web_export_dependencies.gd)

12 個圖鑑模型的網格仍佔 PCK 約 9.87 MB。兵種資料改存圖鑑場景路徑，進入圖鑑或情報視窗時才載入所選模型。冷啟動直接進入同一關卡，已快取的圖鑑模型從 12 個降至 0 個；另外逐一開啟 12 個預覽，均使用正確的高精度模型。這項調整節省首輪資源解碼與記憶體，網路下載量的減少來自上面的匯出排除。[兵種資料](../scripts/enemies/troops/troop.gd) · [共用模型預覽](../scripts/enemies/presentation/enemy_model_preview.gd)

## 繪製與 CPU

道路流線、擊殺碎片和命中爆炸會在首次正式使用前提交一次繪製。原本的微小預熱網格會繼續出現在相機前，直到關卡離場或特效第一次被使用。現在第一幀畫完就隱藏網格，保留池內資源。若該幀已有真實攻擊借走特效，預熱結束時會讓它繼續播放。[道路流線](../scripts/navigation/visualization/road_flow_renderer.gd) · [戰鬥特效池](../scripts/combat/rendering/burst_emitter.gd)

Chrome 158.0.8127.37、SwiftShader、512×288、DPR 1、4× MSAA。對照使用兩個發行包的獨立測試副本，只將開場入口換成同一個測試驅動，載入正式 `scenes/level.tscn`、呼叫正式準備流程，再開啟邊境前哨第一波。種子 1701、倍率 1×、沒有擺塔，取開波後約 4.2 秒。從 WebGL 的實際 draw 呼叫計數，涵蓋一般及 instanced 繪製。

| 階段 | 樣本／版本 | 原版每幀 draw 中位數 | 更新後 | 差異 |
| --- | ---: | ---: | ---: | ---: |
| 開波倒數 | 10 幀 | 135 | 119 | −16 |
| 第一波開頭 | 20 幀 | 188 | 172 | −16 |

第一組軟體對照的戰鬥幀間隔中位數／P95／P99／最大值分別為原版 188.9／616.7／1333.3／1333.3 ms，更新後 211.1／655.4／1205.5／1205.5 ms。更新後同時開啟了遊戲內診斷。這組短測能確認少送了繪製指令，無法用來估算硬體 FPS 增幅。

血條層原本會替每名敵人判斷鏡頭前後、投影螢幕位置並計算填充，即使該敵人身上沒有任何可畫內容。現在先判斷血量、護盾、施法進度、治療與狀態圖示。以同一個 Godot headless 程序、同一台相機及 128 個可見單位測試，兩版各暖機 12 次，再交替測 7 組，每組更新 60 次。表內為每組平均耗時的中位數，只計算狀態列。[敵軍狀態列](../scripts/enemies/presentation/enemy_status_overlay.gd)

| 128 個單位的狀態 | 原版 | 更新後 | 兩版輸出 |
| --- | ---: | ---: | ---: |
| 全部滿血、無效果 | 1.51 ms | 0.72 ms | 0 個四邊形 |
| 32 名受傷、另有 16 名施法 | 2.22 ms | 1.69 ms | 96 個四邊形 |

主選單的日照在每段 7 秒停留期間，只套用一次燈光、環境及全域 shader 參數。4 秒過渡期間仍逐幀更新，離開選圖回到主選單時會重新套用。地塊最後落地時間也改為排程時算一次。另查出主選單的基地與塔燈會消耗玩法的隨機序列，影響固定 seed 重測。端點、塔與道路火把的閃爍時間改採各燈位置的獨立亂數，原本失敗的開場 RNG 回歸已通過。[主選單](../scripts/menus/menu_diorama.gd) · [開場回歸](../tests/menus/startup_loading.gd)

## 在測試者的電腦定位卡頓

點一下遊戲使 iframe 取得焦點，在想觀察的波次按 **Shift+F8**。出現「幀時間記錄中」後照常遊玩。再按一次結束，或等最多 30 秒／3,600 幀。切換到背景也會結束本次記錄。報告文字已選取，可按 Ctrl+C 傳給開發者。開發者直接開啟遊戲網址時，亦可在遊戲 iframe 的網址加上 `?perf=1` 從開場錄製。資料留在頁面，重整會清除。[遊戲採樣器](../scripts/interface/web_frame_capture.gd) · [瀏覽器端計時與報告](../assets/web/shell.html)

- `interval_ms` 顯示實際幀間隔的中位數、P95、P99、最差值，另計超過 33.33 及 50 ms 的幀。找掉幀時先看最慢幀，再對照相鄰的場景、波次、敵人數、塔數及倍率。
- `process_to_draw_ms` 記錄 Godot 進入場景處理到繪製前的主執行緒經過時間。`draw_submission_ms` 涵蓋提交與可能的同步等待。Chrome 的大於 50 ms 長任務與 Godot 的物理耗時監視值有助於辨別主執行緒的壓力。
- `gpu_ms` 使用 `EXT_disjoint_timer_query_webgl2`，每 8 幀對渲染命令取樣，等結果可用才讀。驅動回報計時中斷時丟棄待讀結果。裝置未提供可用取樣時欄位為空。這些欄位的單位是時間；整台機器的 CPU／GPU 使用率需另以系統工具量測。[Khronos 計時擴充](https://registry.khronos.org/webgl/extensions/EXT_disjoint_timer_query_webgl2/)
- `road-first-frame` 與 `road-menu-ready` 分別是自頁面導覽起算的首次引擎繪製和主選單可互動時間。初訪與回訪請分開記錄，也請一併保留瀏覽器 Network 的 PCK、side.wasm 傳輸大小與完成時間。

## 還值得量的三處

1. **後期兵海的分件模型。** 現行目錄 15 種兵未命中既有的 `EnemyGpuModel` 合批條件。普通士兵實際模型有 5 個 mesh surface、最高細節 5,496 個三角形；騎士（quickfeet）模型有 7 個 surface、8,986 個三角形。建議先以普通士兵做一個分件批次版本，同一鏡頭、相同可見數及步態，比較 draw 數、提交時間與實際 GPU 時間，再決定是否移植其他兵種。[敵人模型選擇](../scripts/enemies/rendering/enemy_model.gd)
2. **全螢幕雲層與高 DPI。** 正式關卡有一層底雲及兩層透明薄霧，夜間另有星點與火把。若高解析度的 GPU P95 超過 16.7 ms，先用遊戲既有設定比較同一畫面的 4× 與 2× MSAA；若仍受 GPU 限制，再單獨測最上層薄霧。記錄實際 drawing buffer 尺寸，避免把不同 DPR 混在一起。[雲層](../scenes/environment/cloud_layer.tscn) · [渲染設定](../project.godot)
3. **中文字型與圖鑑素材。** 兩份字型在 PCK 合計 10.21 MB，圖鑑網格另有 9.87 MB。若下一輪主要掉在下載階段，先試字型子集，逐字驗證繁中、英文、數字、標點及動態文案的字形與排版。若仍需縮小首包，再試把圖鑑模型獨立成可按需下載的資源包，測首次開啟、慢網與下載失敗時的普通模型回退。引擎 `index.side.wasm` 單檔另有 44.08 MB，gzip 約 10.61 MB。

## 驗證範圍與重做方式

上傳檔為 `build/Begins-With-a-Road-itch.zip`，42,672,136 bytes，SHA-256 為 `116a5c9d5ec91fe23b073c61be7931d45fb8c49520c81b37b91560070046c1e8`。在 itch.io 專案編輯頁選擇 HTML Game 並上傳整份 ZIP 即可進入站內預覽。[itch.io 上傳步驟](https://itch.io/docs/creators/html5)

最終 ZIP 以 `index.html` 位於根目錄，含 11 個瀏覽器檔案，已驗證 ZIP CRC。從 ZIP 解壓後，以 localhost 父頁嵌入 127.0.0.1 的不同站點遊戲，放在子路徑、使用 sandbox iframe，沒有提供 COOP／COEP。Chrome 以 `crossOriginIsolated=false` 成功載入 Compatibility、單執行緒 WASM、原生導航與主選單；實際點擊「開始遊戲」可進入選圖、解除 Web Audio 暫停，iframe 內 IndexedDB 讀寫成功。測試使用獨立瀏覽器設定檔。尚未在 itch.io 的 CDN 或實際專案頁驗收。[Godot Web 匯出需求](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_web.html) · [itch.io HTML5](https://itch.io/docs/creators/html5)

硬體短測辨識到 Intel UHD Graphics、ANGLE D3D11。初始化期間連續 6 秒收不到頁面心跳，外部監控在 18.77 秒觸發停止，未取得完整硬體幀樣本或 context-lost 事件。依約只跑這次硬體測試，沒有進行後期 GPU 壓測。首個軟體測試的命令列入口亦未產生開波完成標記，已保留原始失敗。後續改用明確的測試開場場景驗證戰鬥，正常發行包另外經正式選單驗收。

第一次 watchdog 收尾後曾查到臨時設定檔仍有 Chrome 背景行程，已限定設定檔清除。後續軟體驗證改為先請瀏覽器關閉，再由外部核對退出。因此硬體短測也保留背景負載這個替代解釋。最終 ZIP 的軟體開場在頁面導覽後 9.55 秒繪出首幀，24.53 秒可操作主選單。這是新設定檔、loopback 和 SwiftShader 的單次結果。真實 CDN 冷啟動、回訪及後期硬體 GPU 幀時間仍待試玩機量測。

原生 headless 驗證涵蓋開場、戰鬥特效、敵軍狀態列、時段光照（62 項通過）及六塔教學展示（249 項通過）。最終 ZIP 的戰鬥測試副本亦記錄到邊境前哨第 1 波、1 倍速、0 塔及實際出現的敵人。其原始幀與截圖位於 `zip-software-battle.json` 和 `zip-software-battle.png`。

在專案根目錄執行下列命令。需已安裝與編輯器相符的 Web release 模板，並備妥單執行緒的導航 WASM。

```powershell
godot --headless --path . --script res://tests/editor/web_export_dependencies.gd
godot --headless --path . --fixed-fps 60 --script res://tests/menus/startup_loading.gd
godot --headless --path . --fixed-fps 60 --script res://tests/levels/time_of_day.gd
godot --headless --path . --fixed-fps 60 res://tests/combat/combat_bursts.tscn
godot --headless --path . --fixed-fps 60 res://tests/enemies/enemy_status.tscn
godot --headless --path . --fixed-fps 60 --quit-after 60000 res://tests/tutorial/demonstrations.tscn
New-Item -ItemType Directory -Force build/itch-web
godot --headless --path . --export-release Web build/itch-web/index.html
python tools/web/package_itch.py build/itch-web build/Begins-With-a-Road-itch.zip
```

本機原始資料在 `.godot/test-results/web-review/`。包清單與壓縮量見 `before-size.json`、`zip-size.json`。軟體戰鬥前後對照見 `before-software-battle.json`、`after-software-battle.json`，跨站載入及音訊見 `zip-software-boot.json`。硬體停止紀錄見 `before-hardware-boot.json`，HUD 微測見 `logic.out`，原始 RNG 失敗與修正後結果分別在 `startup.log` 與 `startup-lamps.log`。編輯器的 Safe save 訊息和部分 headless 測試退出時的 ObjectDB／資源清理訊息也保留在日誌。
