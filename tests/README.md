# 測試

地形石柱：`godot --path . --script res://tests/levels/terrain_mountains.gd`（`--headless` 只驗資料）。驗證 Frontier 兩座石柱各占 3×3 並寫入占格／導航阻擋、不是塔（不能升級或移除）、塔體疊上被拒、道路被裁切、入口擴張避開（含拿掉保留格的反證）、教學關不受影響，以及蓋住地塊或互相重疊的設定錯誤；截圖 `.godot/test-results/levels/mountains/`。

時段光源：`godot --path . --script res://tests/levels/time_of_day.gd`（實際渲染；`--headless` 只驗資料）。以 Frontier 套用早上／中午／黃昏／夜晚，驗證 Sun 顏色／強度／角度、複製後的 Environment、雲色全域參數、陰影與預熱 key 不變、離場與交疊換場的雲色還原、頂列沒有底色、夜晚切換淡色文字與圖示、其他時段維持原深色字、中午等於原設定及四時段畫面不同；截圖 `.godot/test-results/levels/time_of_day/`。

底部部署UI：`godot --path . res://tests/cards/deployment_ui.tscn`。檢查淺弧扇形手牌、懸停置頂放大與離開後回位、無常駐商店牌堆、無 HUD 商店按鈕／基地模型開店、相機拖曳與持牌／單位優先、階段鎖、Esc收回、反覆開關不交易、書籤及繁中／英文兩種尺寸。截圖在`.godot/test-results/deployment/`。原`cards/card_shop`保留購買／刷新／庫存回歸，`tutorial/intro` 的開店焦點追蹤基地模型。`cards/base_upgrade_coins.tscn` 另驗證從基地逐張發牌、購買／刷新與升級共存、塔形進度、硬幣選取及五連點彩蛋。

敵軍情報手動試玩：在 Godot 開啟 `tests/enemies/intelligence_playground.tscn`，按 **F6**。場景會先模擬一種新敵人，點頂部情報圖示即可查看；左側工具可指定兵種、下一種、三種同時出現、重複已知兵種及重設。點基地也能查看商店，F8 停止。使用 `.godot/test-results/enemies/intelligence-playground/progress.cfg`，不寫正式存檔；離場恢復原記憶體進度。這裡模擬通知來源，不驗戰鬥出兵，正式出兵由下列回歸驗證。可加 `--headless -- --verify` 有限驗證工具流程及原存檔雜湊不變。

法術試驗場手動試玩：在 Godot 開啟 `tests/cards/spell_playground.tscn`，按 **F6**。左側選法術、左鍵點地圖施放（拖曳仍轉鏡頭），空白鍵在同一格再放一次；可放出慢速敵人當靶子、預設關掉背景音樂以便聽法術音效，F8 停止。卡牌不消耗，進度寫入測試檔。加 `-- --verify` 會逐一施放每種法術並檢查。

敵軍情報：`godot --headless --path . --max-fps 60 res://tests/ui_slice_a/hud.tscn`。驗證未知敵人實際出生才出現按鈕、點擊消除通知、獨立視窗不開進度頁、多種切換、暫停期間模型旋轉、Tab／Esc、關閉釋放預覽、下一種再通知及跨局已知種類不重複。真實畫面需另外使用 renderer 驗收。

單位檢視：`godot --path . --script res://tests/levels/unit_inspection.gd`（可加 `--headless`）。驗證真實滑鼠／鏡頭 click 仲裁、六塔與方向／多格原點、升級／加成即時數值、選取不暫停、敵人血量／護盾／主堡傷害、正常移動、UI 不穿透、持牌優先、Esc 與暫停、空白／離場清除及死亡敵人的無 Node 快照、重疊的深度優先、固定資料不重建、準備期避讓手牌及 800×600 英文。截圖 `.godot/test-results/levels/inspection_*.png`。

擊殺金幣回饋：`godot --path . --script res://tests/levels/coin_feedback.gd`（可加 `--headless`）。涵蓋時間／空間合併、不延長生命、六個重用節點、滿池省略／合併、鏡頭投影／縮放、畫面邊界、暫停與四倍速、二十隻真實死亡完整入帳及清波獎勵、重複傷害、HUD 限頻／恢復、音效分流／單聲道／限頻／暫停、離場清除。實際渲染截圖在 `.godot/test-results/levels/coin_popup.png`。

完整塔體中心旋轉：`godot --path . res://tests/cards/rotation_pivot.tscn`。驗證正式配置的起始朝向、全體占格中心與整圈不漂移，並以真實 R／右鍵／點放／拖放確認 2×2 塔維持原占地、道路與預覽一致、旋轉卡仍可升級；四方向截圖在 `.godot/test-results/cards/pivot_*.png`。加 `--headless` 可驗證資料與輸入，略過截圖。

第一關「雲海警報」的 F6 入口、短程人工操作及有界命令見 [tutorial/README.md](tutorial/README.md)。`tutorial/intro.tscn` 驗證六波劇情與正式操作，`variants.tscn` 覆蓋略過、升級分支、輸入與雙語版面，`campaign_balance.tscn` 以真實戰鬥及正常收入測六波；`completion_flow.gd` 驗證重玩、下一關與返回。流程測試與自然戰鬥、GPU 畫面驗收分開記錄。

## 道路視覺與建造裁切

最新凹槽／橋頭／寬路流線入口為 `tests/road_refinement/depth_flow.tscn`：1–9／0切十例、R旋轉實際地塊／接口、Space動畫。加 `-- --verify` 同時驗證覆蓋、GPU像素、真正WaveSpawnSchedule配額並產生26張截圖，輸出 `.godot/test-results/road_depth_flow/`。Headless可驗證幾何／資料，畫面與像素另跑真渲染；本輪結果見 [道路修正](../docs/road_visual_and_placement_refinement.md)。

`tests/road_refinement/rules.tscn` 以完整路線 oracle 驗證原生結構判定與放置裁切；`input.tscn` 用實際基礎版迫擊砲L型＋哨塔直線，經真實點牌／拖牌／R／提交／開波驗證。`gallery.tscn` 為唯讀十案例對照，F6後 A全覽、1–9／0聚焦，`-- --capture` 產生11張真實渲染圖。輸出在 `.godot/test-results/road_refinement/`。Windows native debug／release須重新建置以提供route_cells；Web亦需重建，不沿用舊wasm。當次PASS／初輪FAIL／NOT RUN及人工步驟見 [完整紀錄](../docs/road_visual_and_placement_refinement.md)。

波次編輯器回歸亦會移除 ACT／波次控制項，模擬切分支後新腳本仍搭配舊 dock，驗證子介面重建、未儲存／待切換資料、選取及原生 Undo／Redo 保留。`enemies/solid_material.gd` 同時驗證舊 enemy_walk shader 路徑可載入、相容入口與共用材質的實際像素一致；正式模型仍使用同一份共用材質。

保留可驗證目前行為的功能回歸；一次性效能量測與重複截圖場景已清除，功能測試內的重複計時迴圈也已移除，仍保留機率分布及避讓工作量上限等斷言。同一項的 `.gd`、`.gd.uid` 與 `.tscn` 保持在同一目錄。測試資料與預設值盡量獨立於使用者正在編輯的關卡與塔數值。

`godot --editor --path . -- --test-wave-editor` 在實際波次編輯器驗證 ACT／波次新增與刪除、各 ACT 獨立 checkbox（預設勾選）、原生 Undo／Redo 恢復資料及選取、刪到空白後重建、未儲存追蹤與儲存重載。`levels/act_spawn_expansion.tscn` 使用四個 ACT，檢查勾選／未勾選／再次勾選的混合邊界、下一波仍手動開始，以及最後 ACT 不額外擴張；不修改正式關卡。

自動關卡目錄與 DAG：`godot --headless --path . --script tests/levels/level_catalog.gd`，驗證新增／巢狀／刪除檔案、逐層拓撲順序、跨父節點的 sibling ID 排序、掃描順序無關、菱形 AND 解鎖、重複邊、缺失／重複 ID、環及其後代、4096 節點長鏈、保存重載與壞檔保護。`godot --path . tests/menus/level_selection.tscn` 用兩份新 Level 檔驗證自動選項與前置／後代的 01／02 索引、單一延遲預覽、未解鎖按鈕／內部啟動攔截、雙語、實際通關後解鎖、共用場景選中資料與戰鬥中重新開始不誤記通關。可匯出此場景至 Web；第二次以 `?verify_reload=1` 開啟會額外驗證前次的隔離通關檔已持久保存。測試不覆寫玩家資料；輸出在 `.godot/test-results/levels/catalog/`、`.godot/test-results/menus/level_selection/`。

Level 精簡契約亦由上述回歸驗證：ID／檔名推導標題與描述 key，實際選圖雙語切換；`levels/terrain_endpoints.tscn` 檢查缺失端點必須報錯、巢狀變換、模型及多入口保存重載，`levels/act_spawn_expansion.tscn` 檢查自訂端點高度沿用到玩家放置的新入口，實際波次編輯器檢查儲存結果不再包含移除的 Level 欄位。

Web 啟動頁交接回歸：`node tests/menus/web_loading_shell.cjs`，依環境提供 `PLAYWRIGHT_MODULE` 及可選 `BROWSER_EXECUTABLE`。驗證引擎完成／native draw 的兩種先後順序、已知／未知下載進度與失敗訊息保留；加 `--live` 連到正式本機匯出，`--url=...` 可改網址並擷取資源載入、native 載入與主選單畫面。產物在 `.godot/test-results/menus/loading_labels/`。`startup_loading.gd` 另外檢查換場景及主選單首次繪製期間持續保有正確階段 label。

啟動預熱回歸：`godot --path . --script res://tests/menus/startup_loading.gd`。驗證三種正式兵種共用一個 GPU shader 代表、明確保留世界共用材質代表、透明材質不誤合併、共用主 viewport、RNG 隔離、資源保留、關卡不重複預熱及 MSAA 改變後補漏；headless 跳過像素／GPU 驗證。

三種兵 GPU 模型回歸：`godot --path . --script res://tests/enemies/enemy_gpu_models.gd`，比對原動畫與 GPU 的頂點／法線／配色、Quickfeet 3 倍播放、停止姿勢、三批混合容量成長與 slot 回收。`godot --path . --script res://tests/enemies/enemy_gpu_render.gd` 以主 viewport 比對 Quickfeet／Heavy 原模型和 GPU 在三種姿勢的像素，必須使用實際 renderer；JSON 與截圖放 `.godot/test-results/enemies/`。

選圖後載入與預熱回歸：`godot --path . --script res://tests/menus/scene_loading.gd`。使用真實主選單檢查未知階段、工作計數單調遞增、兵種代表實際繪製、背景輸入與開波鎖定、RNG／正式敵群隔離、清理及恢復開波；另以 fixtures/loading_target 驗證準備失敗與取消可回到主畫面，這兩個案例會印出預期的轉場錯誤。截圖在 `.godot/test-results/menus/loading_visuals.png`。一般主選單完整往返仍由 main_menu 回歸驗證。


`fixtures/test_artifacts.gd` 在本機寫入 `.godot/test-results/`；Web 匯出的 res:// 為唯讀，因此測試暫存改用瀏覽器內的 `user://test-results/`。瀏覽器 runner 可另外把 console 結果保存至本機 `.godot/test-results/`。正式匯出排除這些測試。

| 目錄 | 範圍 |
| --- | --- |
| `cards/` | 卡牌命名、配置、放置、輸入、商店與旋轉提示 |
| `construction/` | 獨立複合地塊、批次預擺、幾何加成、真輸入及 A／B／C 對照；見 [原型說明](../docs/construction_prototype.md) |
| `tower_tile_editor/` | 自由多格塔編輯器及即時試玩；rules 為資料／占位／路線回歸，input 必須真渲染；見 [工具說明](../docs/tower_tile_editor.md) |
| `relics/` | Phase 3 疊加升級、24 件遺物（含 base_relics 基地遺物）、抽取、協同、真實迫擊砲與實際拖放／三選一 |
| `traffic/` | Phase 2 三種臨時設施、選路倍率、壽命、預覽差異及商店 |
| `synergy/` | Phase 4 六新兵、群體分配、硬性選路、敵軍能力及 A–D 可玩場景 |
| `balance/` | Phase 5 十五波、Boss、勝敗／重開、七策略、獨立帳本、參考場與預留驗證；見 [量測入口](balance/README.md) |
| `combat/` | 塔、障礙物、索敵、攻擊、實際繪製與特效 |
| `enemies/` | 兵種資源、移動、MultiMesh、狀態與視覺避讓 |
| `menus/` | 開始選單的明確橋景／介面、雙語設定、尺寸與真正進入關卡 |
| `levels/` | 波次排程、ACT 擴張、地形端點、時間線、暫停、清理與鏡頭 |
| `maps/` | 地塊放置、變種與浮起動畫 |
| `navigation/` | 入口圖、候選路線、配額、多入口與編輯失效 |
| `editor/` | 實際波次編輯器、Undo／Redo、儲存重載與熱重載 |
| `fixtures/` | 固定卡牌、道路、像素比對基準與輸出路徑工具 |
| `native/` | 不依賴 Godot 畫面的 C++ 核心測試 |

在專案根目錄執行，將 `godot` 換成你的 Godot 4.7.2 執行檔：

```powershell
godot --headless --path . res://tests/levels/level_flow.tscn
godot --headless --path . --script res://tests/levels/result_actions.gd
godot --headless --path . res://tests/levels/terrain_endpoints.tscn
godot --headless --path . res://tests/levels/wave_spawn_groups.tscn
godot --headless --path . res://tests/levels/road_flow_preview.tscn
godot --path . res://tests/levels/road_flow_preview.tscn
godot --headless --path . res://tests/levels/road_flow_continuity.tscn
godot --path . res://tests/levels/road_flow_continuity.tscn
godot --headless --path . res://tests/levels/level_teardown.tscn
godot --headless --path . --script res://tests/navigation/portal_graph.gd
godot --path . res://tests/cards/card_shop.tscn
godot --path . res://tests/cards/card_drag_placement.tscn
godot --path . res://tests/combat/attack_area.tscn
godot --path . res://tests/levels/act_spawn_expansion.tscn
godot --path . res://tests/levels/pause_menu.tscn
godot --path . res://tests/levels/camera_orbit.tscn
godot --headless --path . res://tests/levels/tower_pointer_input.tscn
godot --headless --path . res://tests/levels/build_undo.tscn
godot --path . res://tests/enemies/enemy_status.tscn
godot --editor --path . -- --test-wave-editor
godot --editor --path . -- --test-card-resource-refresh
```

滑鼠 hover、像素取樣與動畫截圖測試需要實際渲染；`--headless` 適合資料與排程驗證。JSON 與截圖由 `fixtures/test_artifacts.gd` 建立目錄，寫入 `.godot/test-results/<功能>/`；log 及其他暫存也放 `.godot/`。這些產物不進版本控制或遊戲匯出。Web 驗證見 [工具說明](../tools/README.md)。

`pause_navigation`、`level_hud` 與 `pause_menu` 驗證 Tab 倍速循環、Esc 暫停／繼續、按住不重複觸發、立即暫停、1x／2x／4x 恢復、介面動畫、鏡頭及護盾投影、交易鎖定與重新開始。

`road_flow_preview` 驗證跨群組加總、兵種 Hover／移開、按鈕標題保留入口篩選、雙入口同兵種的實際 GPU 線段／流量資料隔離、篩選動畫相位獨立、分岔／合流／環路／雙向區段、多入口的獨立按鈕／實際配額、零配額入口、任一按鈕實際點擊開波、無有效路線、非選取兵種成本與幾何失效、RNG／正式配額一致性、列表溢出，以及開波、清波、ACT 選入口、暫停、重開和卸載。渲染模式額外送入實際滑鼠事件並比較明暗漸變相位及無中心線畫面，並驗證動畫不改變 mesh、直段／圓角、雙向中央位置與複製重合線形的像素一致性（允許一階 8-bit 輸出量化差異），輸出 `levels/road_flow_*.png`；headless 不宣稱像素通過。人工驗收可在 editor 開啟 `tests/levels/road_flow_playground.tscn` 按 F6：開始下一波按鈕內有三兵種，下方為兩入口環路，hover 篩選、移開恢復，按開始下一波確認中心線收起；F1／F2 暫時讓出玩家中心線。測試地形及波次為獨立實例，不修改 Frontier。

`road_flow_continuity` 使用獨立 viewport，驗證四種朝向的路口解析圓角、原直角區透明、接合無縫、雙向中央重合與獨立行進相位、重合透明度聯集、真正端點圓頭與 48 primitive 滿容量十字接點，四種朝向的 1／16 流量差之細→粗／粗→細線寬實測及接點透明度連續性，以及長短支路匯流後的完整相位、環路重訪同一條有向邊、雙向重疊、70 個抵達時間不截斷、週期邊界及篩選快取。渲染模式在每次行程經過的邊中點與終點直接取樣，確認亮段確實顯示到終點；另取樣軟尾與不應亮起的時刻，並以獨立最小距離計算檢查查表的小數時刻。Web 由瀏覽器保存 console JSON，略過不可寫入 res 的檔案輸出。輸出 `levels/flow_continuity_*.json/png`；headless 不宣稱像素驗證。

`road_flow_preview` 亦涵蓋共用 prepare_for_play 的多入口鎖定／恢復、設定頁隱藏所有入口及中心線、配額／RNG 隔離，以及匯出後兵種清單不與標題重疊。結構計數使用 CPU 幾何與網格長度，避免 Web 浮點紋理讀回截斷與 GPU buffer 讀回；完整場景的紋理複製重合測試限 Windows，Web 的同等聯集像素驗證由 road_flow_continuity 的獨立 fixture 負責，不把截斷過的資料寫回遊戲紋理。

`level_teardown` 驗證不同倍速、按鈕／內部開始入口，以及開場等待、尚未出生與存活敵人的關卡清理。一般渲染模式加 `-- --window-close` 會啟動 2x 手動開波視窗，可手動關閉檢查退出錯誤；加 `--4x`／`--direct` 可切換其他情境。

`combat/tower_restoration.tscn` 驗證恢復五塔資源／模型／音效、舊塔優先索敵、延遲落地爆炸不重複傷害、全體／單體／方向區分、四向手牌預覽／消耗放置、兵營雙友軍與駐點、反擊、固定行程暫停／繼續、死亡／5 秒重生／塔移除、等權塔種與每塔候選權重。可 headless 或實際渲染。人工 F6 開啟 `combat/tower_restoration_playground.tscn`；加 `-- --smoke` 自動開波並輸出準備／戰鬥截圖至 `.godot/test-results/combat/`。測試資源不寫回 Frontier。商店 UI 回歸使用獨立價格，避免正式塔售價影響動畫／交易測試。

`enemies/enemy_status` 驗證同類減速取最佳強度與最長剩餘時間合併，涵蓋兩種施加順序、到期、短／長刷新及敵人重用；另使用 fixtures 內的舊版繪製進行像素比較，包含分散與重疊順序、不同圖示、圖集／容量成長、樣式烘焙、移除與重用；headless 會略過像素比較。`cards/card_preview` 與 `combat/combat_preview` 雖名為 preview，仍驗證實際輸入提交及攻擊繪製，供 Web 比對使用。

過去的壓測數字僅保留於 [歷史摘要](../reports/performance_2026-10-20.md)，不代表本次回歸結果。未來若需要新的負載量測，依當時問題建立測試並保存當次方法與樣本。

`godot --path . --script tests/enemies/solid_material.gd` 核對道路／木橋的 surface 合併、塔／三兵種的材質身分、烘焙步態參數、特殊材質排除，以及原 StandardMaterial3D 與共用材質的實際像素差異；結果放 `.godot/test-results/rendering/shared_material/`。Headless 只驗證資料，不能替代像素檢查。工具由測試引用，正式匯出仍排除 tests／tools。

`camera_orbit` 使用實際輸入與獨立 viewport 驗證旋轉速度上限、目前角速度平滑過渡到目標角速度、加速／反向／減速一致、快速多圈不累積及放開後停止、正反向完整畫圓、變動半徑、地面／非卡牌 UI 起拖、左鍵平移跨過商店卡牌／放開、右鍵由卡牌起拖旋轉、中心死區、跨 UI 捕捉／放開、左鍵卡牌排除、點擊與拖曳分流、暫停選單及地形不變。`camera_limits` 保留方形平移範圍與 0.6x 縮小限制驗證。

`tower_pointer_input` 使用獨立地形及正式關卡場景，從 viewport 注入右鍵並經相機 deferred 點擊仲裁；驗證點塔不刪塔、點空地不免費生成哨塔，取消選牌／暫停恢復／關店／波次結束也不重新開啟舊工具。另確認塔牌右鍵旋轉、法術右鍵取消不消耗、右鍵拖曳轉視角；不寫入玩家存檔。支援 headless 輸入邏輯驗證，不能代替 GPU 畫面驗收。`combat/towers` 僅在舊工具測試段明確啟用 `manual_input_allowed`。

`cards/card_drag_placement` 使用獨立 viewport 與實際滑鼠輸入驗證較小的 hover 上提、選中上提與平滑切換、卡面搖動及穩定命中範圍，另驗證手牌拖放、點選後點地圖、有效／無效落點、拖到手牌或商店牌背時取消選取、UI 排除、保留旋轉、鏡頭不被起動，以及 Esc／暫停／開波／離開視窗取消。拖曳預覽截圖與結果寫入 `.godot/test-results/cards/`。

`combat/attack_area` 驗證格子資源儲存重載、Sentry 例圖、四向旋轉、預覽／索敵／威脅一致、非圓形遠角目標、範圍外近敵不搶目標、Resource 修改失效、新道路稀疏影響與圓形備援。預覽截圖與結果寫入 `.godot/test-results/combat/`。原有 combat／towers 的圓形回歸使用獨立範本，避免設計師修改 Sentry 範圍影響測試。

`--test-card-resource-refresh` 透過已啟用的編輯器外掛啟動測試，驗證修改塔範圍 offsets 時的新舊商店卡面、腳本熱更新、部分節點重建與離場通知。測試只修改複製的 Resource，不儲存正式塔資料；結果寫入 `.godot/test-results/editor/`。可使用 headless 編輯器驗證節點生命週期。若正式專案的 GDExtension 被另一個編輯器鎖住，使用預先完成匯入的隔離專案副本（保留 assets、scripts、scenes、addons、測試 fixtures 及本測試，啟用相同編輯器外掛），勿移除正式專案的擴充或關閉使用者的編輯器。

設定頁面回歸併入 pause_menu：文字單選與文字開關、透明背景與遮罩還原、底線動畫、分類、雙語、實際滑鼠、長清單與滾輪輸入隔離、返回及重新開啟；截圖位於 .godot/test-results/settings/。
設定 hover 回歸亦驗證 Light／黑色、移入移開均維持原尺寸且布局寬度不變、文字開關在仍有焦點時收回底線，以及切換語言保留控制項與動畫進度。
設定主畫布回歸另外核對共用 viewport／canvas 與主 HUD Label 的文字像素一致性，驗證空白邊緣及內容區的背景點擊／旋轉／平移／縮放隔離、Tab 焦點限制、鍵盤啟用及返回後鏡頭恢復；level_teardown 也涵蓋設定開啟時移除 HUD 的鎖定清理。
開始選單的實際渲染回歸：`godot --path . --script res://tests/menus/main_menu.gd`。檢查 F5 入口、固定模型實例、三種視窗尺寸、相機取景、設定頁與 Home 隔離、語言／抗鋸齒沿用至關卡、選圖／返回／Esc、唯讀地形取景、實際 Level 規模與真正場景切換及第一波手動準備。本局設定另檢查同場景與 viewport、下一步不直接開局、切換前後固定介面位置／尺寸與相機不變、兩欄、兩排內容完整位於原描述區、暫定單選互斥與開關、雙語、三種尺寸、逐步返回並保留值、滑鼠返回保持焦點與底線持續展開、Esc 回退後焦點不留在隱藏選項、最後發出一次包含地圖及暫定值的啟動意圖，以及新主畫面恢復預設值。亦取樣各次切換的完整白畫面，驗證過渡期間阻擋 Esc／重複操作、3x 戰鬥暫停後回主畫面、離場按鈕背景的白底像素檢查、舊關卡釋放、再次開始恢復全新進度且保留設定；`level_hud` 另檢查返回主畫面的雙語文字。結果與截圖在 `.godot/test-results/menus/`。

`navigation/debug_overlay.tscn` 驗證 F1 當波各兵種行程與目前圖的全部 vertex 編號／位置、預設隱藏、關閉隱藏、不逐幀重建，以及戰鬥行程固定時節點仍隨路網更新。實際渲染截圖保存於 `.godot/test-results/navigation/f1_vertices.png`。

`godot --headless --path . --script res://tests/navigation/loop_erasure.gd` 驗證建池去環、節點與連續分段重建、去重後的正負原始評分、嚴格門檻、256 名敵人的配額與 32×32 合成房間網路；地形位於 fixtures/route_loop_fixture.gd，不改正式地圖。效能原始樣本保存在 `.godot/test-results/navigation/loop_erasure_256/`，當次精簡結論見 [去環量測摘要](../reports/loop_erasure_2026-10-22.md)。

`godot --headless --path . --script res://tests/navigation/route_batch.gd` 驗證輕量計畫摘要、按需除錯聯集、256 名批次配額與單筆一致、跨群組一次準備、共用唯讀路線／世界座標、快照與地圖 transform 隔離，以及獨立移動進度。效能對照產物位於 `.godot/test-results/navigation/route_batch_256/`，結論見[當次摘要](../reports/route_batch_2026-10-22.md)。
`godot --headless --path . --script res://tests/navigation/road_traffic.gd` 驗證 road_traffic_weight 兵種在其他兵種分配後規劃，並以 Max 加負權重走人最多的道路。

`godot --headless --path . --script res://tests/navigation/native_candidates.gd` 驗證 C++ 批次候選與 scalar 抽樣加腳本去環參考逐條一致，涵蓋節點／分段／來源順序、共用分段表、正成本轉換、signed 評分、嚴格門檻、Uniform／Softmax 與 256 名配額。`fixtures/candidate_walk_reference.gd` 僅供測試；正式運算位於原生核心。`tests/native/candidate_walk.cpp` 可用 C++17 獨立編譯，輸出放 `.godot/`。

## 手動重現 256 混兵場景

開啟 `tests/enemies/mixed_256.tscn` 後按 F6，或執行 `godot --path . res://tests/enemies/mixed_256.tscn`。這是獨立試驗場，不修改正式入口；載入完成後手動按「開始一局」，不會自動生怪。

本分支已整合 Boot／DisplayWarmup／選單轉場；直接執行此試驗場不經啟動預熱，完成建池後即可手動開波。首次模型／材質使用成本可能仍在首次出兵發生；不要套用歷史預熱或舊 CPU 模型版本的數字。顯示準備回歸由 menus/startup_loading 與 scene_loading 負責。

場景沿用 Web 報告的 32×32／801 道路格、16 座 Sentry、Soldier 86／Quickfeet 85／Heavy 85，同刻生成。兵種使用測試副本：生命 1,000,000、速度倍率 0.45、波次速度 2.5，其餘跟隨目前 Resource。鏡頭支援原有拖曳旋轉、平移與縮放，F1／F2 可查看路線與威脅，建造輸入鎖定。

「清場並再次開波」移除現有敵人與未完成攻擊，保留地圖、候選快取、renderer 及已載入資源；不必等高血量敵人走完。「重新載入場景」重建場景；Web 的首次頁面載入請重新整理瀏覽器。場景沒有自動計時、P99 收集或報告輸出，不與歷史量測數字混用。

Web 匯出及啟動方式（將 `godot` 換成可用執行檔）：

```powershell
./tools/web/export_test.ps1 -Godot godot -Scene res://tests/enemies/mixed_256.tscn -OutputDirectory .godot/manual_mixed_256_web
python tools/web/serve_web.py --directory .godot/manual_mixed_256_web --port 8993
```

開啟 `http://127.0.0.1:8993/index.html`。此測試匯出保留供手動操作，正式 Web 匯出仍排除 `tests/`。

`traffic/` 驗證 Phase 2 標籤、權重、三波設施、雙池商店與真實輸入／流量差；入口及人工步驟見 [traffic/README.md](traffic/README.md)。

Phase 3 的分段自動化與人工操作見 [relics/README.md](relics/README.md)；獨立 `relics/playground.tscn` 提供六塔、同種手牌及逐件授予遺物。現有 ACT／流量／交通設施回歸已在 ACT 邊界先完成遺物選擇。

Phase 4 `synergy/` 的 routing／combat 回歸與實際渲染 input 驗證六種敵軍、整群分流、最短／最新路線、嘲諷／治療／飛行／癱瘓及預覽一致性。F6 開啟 `tests/synergy/playground.tscn` 可操作 A–D 四種雙入口協同波次；詳見 [synergy/README.md](synergy/README.md)。

## Phase 1–4 接手時的代表性回歸

目前版本、2026-10-23 Offboarding 的本次 PASS、歷史 PASS 未重跑及 NOT RUN 集中在 [HANDOFF](../docs/HANDOFF.md)。下列命令是既有測試入口，不表示之後的每個版本都已通過：

```powershell
godot --headless --path . res://tests/navigation/route_distribution.tscn
godot --headless --path . res://tests/navigation/multiple_starts.tscn
godot --headless --path . res://tests/combat/tower_restoration.tscn
godot --headless --path . res://tests/relics/stacking.tscn
godot --headless --path . res://tests/relics/rewards.tscn
godot --headless --path . res://tests/relics/mechanisms.tscn
godot --headless --path . res://tests/synergy/routing.tscn
godot --headless --path . res://tests/synergy/combat.tscn
godot --headless --path . res://tests/synergy/visuals.tscn
godot --path . res://tests/levels/road_flow_preview.tscn
godot --path . res://scenes/level.tscn --quit-after 180
```

`synergy/visuals` 把偵查兵痕跡、被癱瘓的塔變暗與兵營友軍血條擺在同一畫面，印出 `SYNERGY_VISUALS:{...}`，5 秒後切到友軍特寫；可用 `tools/web/export_test.ps1 -Scene res://tests/synergy/visuals.tscn` 匯出到 Web 目視比對。

每次用不同的 `--log-file` 保存原始輸出；測試的固定 JSON／截圖位置可能覆寫前次產物，必要時先複製保存。Windows GUI 執行檔可用 `Start-Process -PassThru -Wait -WindowStyle Hidden` 等待。判定須同時檢查退出碼、完成標記、斷言與 GDScript error；正式關卡最後一項只有有限啟動 Smoke，不代表完成九波或驗證完整 Run。

本次原始結果在 `.godot/offboarding-2026-10-23/`，前次 synergy／traffic／relics 產物先複製至其中 `prior-results/`。本次沒有重建 native、執行 release 專用測試或重跑全部 input／editor；Web wasm／瀏覽器、長局平衡及效能仍未驗證。不要把歷史 471 項 Phase 4 結果寫成本次總數。

## 20＋1 塔體與預覽

- [tower_visuals/rules.tscn](tower_visuals/rules.tscn)：原基礎版資源、四向提交、升級與實際商店21份抽取。
- [tower_visuals/combat.tscn](tower_visuals/combat.tscn)：真正的目標邊界、砲口、傷害、迫擊砲快照與巡航。
- [tower_visuals/input.tscn](tower_visuals/input.tscn)：必須渲染；全部21份的真實選單／補牌／旋轉／放置／升級與開波。兵營fixture預建道路廣場，仍走正常權威檢查。
- [tower_visuals/gallery.tscn](tower_visuals/gallery.tscn)：人工1–6／R／A；加 -- --capture 會存六塔等級與射程對照圖。

規格與限制見 [塔體與預覽](../docs/tower_visuals_and_preview.md)。

## UI Slice A

F6 或命令列執行 res://tests/ui_slice_a/hud.tscn；headless檢查保存、四塔卡池、通知／暫停與RNG，實際渲染另檢查真實滑鼠／鍵盤、十種模型、三種尺寸並輸出截圖。測試使用隔離保存，不寫玩家通關檔。現行商店四商品＋重刷牌，情報需實際遭遇後解鎖；取代本文件較早的雙排及準備期直接情報假設。結果、依賴與限制見 [UI Slice A](../docs/ui_slice_a.md)。

2026-11-19 入口直接放置／資訊精簡回歸：`levels/act_spawn_expansion` 覆蓋四區、只排除上次區域、同區回退、獨立路優先、受阻早合流、路長／占格／舊路保護與 native 真實出兵；省略方位按鈕，等待玩家直接點落點，拒絕被排除區域，暫停／相機拖曳不誤放。`levels/wave_expansion` 加速完成十五波、兩次玩家入口放置及事件／遺物串接；`levels/road_flow_preview` 驗證文字 Hover、事件後最終入口數量、鐘擺邊界／固定點擊區／暫停與真正出兵一致；`ui_slice_a/hud` 驗證逐筆未讀 Badge、遺物收合及 800×600 下方展開。完整入口及預設見 [現行規則](../docs/ui_ux_expansion.md)。

## 精銳與支援敵人

- `enemies/elite_playground.tscn`：F6 人工試玩；四組配方、100 金幣、觀察／實戰切換，使用隔離遭遇存檔。`-- --verify` 以一般遊戲時鐘驗證真實吹號、加速與召喚。
- `enemies/elite_enemies.tscn`：有界 headless 回歸，檢查五種 Resource、外觀／姿勢、停步與癱瘓、加速獨立到期、逐隻出籠、原路快照、兩層存活上限、金幣、單次結算與 abort 清理。
- 驗證結果與既有 synergy 零秒步長測試的限制，見 [新敵人說明](../docs/elite_enemies.md)。
