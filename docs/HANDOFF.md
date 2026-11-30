## 2026-11-30 六塔展示模型與特性

## 2026-11-30 main ? Sandbox ??

?????? 43f2e4d ?? origin/main 4ca120b????? tutorial.tres ?? Sandbox ???????????? main ???????????????HUD ????????? main ???headless ?? exit 0???62/62???97???15? result_actions ???????? exit 0??????????????? PASS?????????????? GPU?Web??? .godot/sync-main-2026-11-30?????????????? sandbox ?????? stash ??? main ??????

正式塔牌配方取代空配方，避免多格塔回退成舊單格模型，起終點換正式營帳／城堡。迫擊砲三輪士兵→獵犬→飛行獸，弩箭雙朝向、舷砲雙側道路、兵營空中穿越；教學與圖鑑共用，中英說明同步。最新 headless 展示 240 項、分支與小視窗排版 138 項通過，1306 個翻譯值一致。原失敗、警告與命令見 docs/tutorial_campaign.md 最後章節；未跑新的 GPU，未提交／推送。

# Routing Sandbox — Phase 5 交接

## 2026-11-30 教學展示與凍結調查修訂

本輪基於 8d0b649，未 commit／push。六塔展示改成沿窄路移動的敵軍，交叉火力四路都進入射程；可點塔／敵人看正式詳情，觀看前與中途可跳過，旋轉交給原鏡頭。基地／入口介紹改鏡頭帶看，聚光燈只標實際操作目標，對話依情境改位置／寬度並避讓目標。移除第二波前常駐的重看按鈕，在「進度 → 防禦塔」新增可隨時開啟的獨立攻擊展示；原戰場維持暫停，關閉恢復倍率與原鏡頭。

修正了可重現的預熱網格殘留（舊版開關四次留下 1／2／3／4 個相機子節點）、離場後 deferred 導航／地塊更新、全域命中火花引用；另保護道路 shader 資料邊界、重用攻擊 Mesh。六塔循環、圖鑑立即關閉、正式單位檢視、法術、地塊、撤回與結算都有針對性回歸，本輪最終展示 213、完整教學 95、分支與版面 138、單位檢視 101、撤回 19、轉場 15 項通過，1300 個翻譯值一致；命令和原始失敗見 [tutorial_campaign.md](tutorial_campaign.md)。圖鑑舊測試五項 PNG 專用斷言與目前精銳／支援敵人的圖示規格不符，保持原失敗。

玩家兩次凍結仍未定位為同一根因；原始日誌的 native stack 落在 NVIDIA OpenGL。唯一獲授權的 GPU 短測由 30 秒外部 watchdog 結束，約 26 秒記錄持續更新、第三輪敵軍、資源穩定，未新增原生崩潰；沒有完成標記，記為短測未重現／有界中止。沒有後續 GPU 重跑，側舷砲 GPU 與久留仍待驗證。F6 `tests/tutorial/render_probe.tscn` 可保留下一次 JSONL／圖片，手動短測規則與操作入口見 [tests/tutorial/README.md](../tests/tutorial/README.md)。

## 2026-11-30 本地與遠端同步

先以 76cd643 保存本地「雲海警報」六波第一關與既有 Frontier 空值移除，再合併 origin/experiment/routing-sandbox 65a007e（含 origin/main a61f32e）。保留新城堡、營帳、守衛、敵人呈現、主畫面與預熱更新，以及本地教學／採購／示範／撤回流程。AGENTS 衝突保留雙方紀錄；舊三波教學測試由新版六波流程取代；CSV 自動整合後重新匯入 translation，雙方 key 無遺失。

本次 headless 匯入完成，完整流程94、分支137、轉場15、自然戰鬥29、撤回19、右鍵11項全部通過。自然六波通關剩12HP；翻譯逐值比對無差異。仍有部分退出 ObjectDB／Resource 清理警告；既有 Bridge Start2 道路缺陷保留，未跑 GPU／Web。日誌 .godot/sync-2026-11-30。依同步要求正常推送目前分支，不修改另外 main 工作樹或三份 stash。下方未提交註記為先前快照。

## 2026-11-30 第一關：雲海警報

基於 `experiment/routing-sandbox`／`fe4e254`，完成兩幕六波的劇情首關，本輪未 commit／push。使用者原有的 Frontier 30 行空值移除保持原樣。F6 開 `scenes/levels/first_campaign.tscn`，或 F5 從第一關正式選圖進入；每次可選完整／略過引導，正式試玩會保存通關進度。

修正買交叉火力後刷新回退購買的根因：舊 rerolled 連線無條件回 BUY_NEW，購入後卻解除刷新規則。現在依成功交易與持牌前進，只有刷新教學接受刷新；UI、點放／拖放／快捷鍵與真實 API 共用政策。教學配方改成無價格的 TutorialCardRecipe，取正式塔價。波一後補足兩次採購＋一次刷新＋餘額（現 92），另給三塔；首波兩名護衛與射擊支援。加入六塔真實射程／攻擊的隔離演練、撤回及轉向重放、五塔免費升級、依選擇提示新法術、遺物→玩家選新入口→補防提醒、事件及普通通關／下一關。完整設計、檔案責任、經濟與驗證見 [tutorial_campaign.md](tutorial_campaign.md)。

本次 4.7.2 有界單實例 headless：第一關流程 94、略過／五個 Lv.2 分支／輸入／雙語三尺寸 137、實際重玩／第一關至 Frontier／返回 15、自然戰鬥 29；另有原焦點幾何、商店、法術、拖放、目錄通過，撤回 19、右鍵 11、事件 295。自然戰鬥採正常收入再投資，六波後剩 8／20 HP，固定種子與部署保存在日誌。中英 translation 已重新匯入，1292 個語言值與 CSV 一致。未執行 GPU、Web 或長時間壓測，人工清單在 [tests/tutorial/README.md](../tests/tutorial/README.md)。

保留兩類失敗：拖放四項動畫斷言是 fixed-fps 與實際時間混用，改用 max-fps 60、保持測試及產品不變即通過；舊 result_actions 的 Frontier→Bridge 被原始 Start2 非道路格擋住（37,0,0，tile 0），且舊測試將 Bridge 視為末關，與目前五關目錄不符。Bridge 場景／Level／TerrainLayout blob 與開始 HEAD 相同，本輪未改這份地圖及後半測試。完整第一關→Frontier 已獨立通過。日誌及命令在 `.godot/test-results/tutorial_campaign/`；原始失敗未覆寫。匯入 Safe save 與部分退出 ObjectDB／resource 警告仍記錄，無 GPU 驗收結論。

## 2026-11-30 main／sandbox 整合

以 sandbox `91c1c86` 合併 main `635b73b`，保留兩邊功能及使用者已提交的 Highroad 波表。三個文字／二進位衝突為 AGENTS 與中英 translation：工作紀錄合併保留，翻譯以合併後 CSV 重新匯入；雙方 key 無遺失，1114 個語言值逐項相符。程式自動合併後另驗證基地遺物、障礙與新敵人／卡牌流程。

本次 Godot 4.7.2 headless 通過：`tests/levels/build_undo.tscn` 19、`tests/levels/tower_pointer_input.tscn` 11、`tests/relics/base_relics.gd` 160、`tests/levels/terrain_mountains.gd` 14、`tests/enemies/elite_enemies.tscn` 89；`tests/enemies/intelligence_playground.tscn -- --verify` 通過。SceneTree 腳本使用 `--script`，其餘以場景啟動，皆加 `--headless --path . --max-fps 60 --quit-after 900`，APPDATA 隔離於 `.godot/spell-feel/user`。Frontier 15 波的 Boss 距基地／路長限制實際讀值仍是 6／8。

匯入 exit 0，保留 Safe save 及部分行程的 ObjectDB／resource 退出警告。`tests/menus/main_menu.gd` 在 headless 等待 `frame_post_draw`，1800 幀上限結束但沒有完成標記，不能算通過；主選單新路面、色階及其他 GPU／Web 外觀尚待實際驗收。原始日誌 `.godot/merge-main-*.log` 留本機。同步兩個遠端分支與本工作目錄，不修改另外的 main 工作樹或三份 stash。以下未提交等措辭屬各輪歷史快照。

## 精銳與支援敵人第一版

已新增精銳士兵、精銳重裝兵、大型飛翼獸、號角手與老鼠收藏家；鼠群移速改為 1.125。兵種會出現在波次編輯器，正式波表留待試玩後調整。從 `tests/enemies/elite_playground.tscn` 按 F6 可直接觀察／建造實戰，四組配方、隔離進度；完整數值、參數入口、模型來源及驗證紀錄在 [精銳敵人](elite_enemies.md)。本輪僅實作，沒有 commit／push。

## 2026-11-29 商店貼角與獨立敵軍情報

商店角度改為獨立 1.5°、右側 8px，底部布局 8px 並補償原 CanvasLayer 的 5px 位移；手牌弧度不變，原商品交易與基地發牌保留。敵軍情報只在圖鑑未知種類實際出生後出現；點擊消除該批通知，關卡內開獨立旋轉模型＋文字視窗，多種可左右切換，關閉／Esc／點遮罩返回。資料與模型共用圖鑑來源，HUD inspection 借用暫停及鏡頭鎖，關閉釋放預覽並恢復原倍速。已知種類跨局不重複通知。

本次 Godot 4.7.2 headless：情報／HUD 124 checks 通過（含英／中 640×480 布局、真實出生與 GUI 切頁、暫停旋轉、Tab／Esc、清理及再次通知）；部署 UI 34 checks 通過，卡牌四角都在畫面內且靠近右下。商店交易回歸 failures=0。日誌 `.godot/test-results/cards/base-coins/intel-hud-layout-console.log`、`shop-corner-deployment-final-console.log`、`shop-corner-console.log`；初次測試腳本變數重名與貼角未補償偏移的失敗結果保留在同目錄。匯入退出碼 0，曾有 Safe save failed；部分測試仍有 ObjectDB／resources 退出清理警告。沒有實際 GPU 外觀驗收，未 commit／push。

## 2026-11-29 基地商店與圖形進度

商店 HUD 按鈕及商店內「基地升級」按鈕已移除。準備期點基地同時展開四商品、刷新牌與可選升級硬幣；商品由基地投影逐張飛出，購買／刷新與升級各走原驗證。基地周遭不再顯示選項名稱或門檻說明，只留等級與每座一格的塔形進度（每排五個，已完成亮金色）；效果與發牌頻率保留在硬幣 tooltip。已記錄的里程碑保持填滿，滿級只留等級。教學文字與焦點改為基地，點空白／Esc 收合，五連點彩蛋保留。此條取代下方歷史的補給箱雙入口描述。

驗證：Godot 4.7.2 headless 基地 77 checks、部署 UI 28 checks、完整教學、拖放與指揮官法術通過。商店交易回歸原先等待 0.4 秒，會在新的逐張發牌未完成時點刷新，造成五項連鎖失敗；已改為最多一秒等待實際完成，仍檢查自然完成、售出隱藏與原交易金額。原失敗結果保留在 `.godot/test-results/cards/base-coins/base-shop-trading-console.log`，更新等待後的 `base-shop-trading-v2-console.log` failures=0；其他日誌同目錄 `base-shop-*`。匯入時曾出現 Safe save failed（未提供目標檔名），匯入仍完成且退出碼為 0；未改引擎或系統設定。部分行程有既有 ObjectDB／resources 退出警告；未啟動 GPU、未驗收實際畫面、未 commit／push。

## 2026-11-24 Event UI Art Slice A

特殊事件改為置中暖白視窗與共用桌遊牌，保留戰場背景。九事件的 18 個選項各有幾何 SVG 插畫，未知事件有備援圖。卡牌高度隨文案調整，窄視窗可捲動；測試範例也確認三卡並排。事件結算仍由原管理器即時執行，世界選塔、付款、後續效果及所有觸發和機率沿用原資料與流程。介面結構見 [特殊事件](special_events.md)。

Windows Godot 4.7.2 特殊事件 295 項、HUD 與拖牌回歸均通過。繁中／英文渲染批次涵蓋 1280×800、800×600、640×480，包含商人按壓、hover、金幣不足、離場及三卡版面。驗證入口在 [tests/events](../tests/events/README.md)。本輪未重匯出 Web，未跑十五波完整遊玩，未 commit／push。

## 2026-11-20 Enemy Art Slice A 第二輪

以 Blender MCP 更新七份來源與 GLB。盾衛兵改寬厚身形與城門紋大盾，重裝兵改羽飾板甲與雙手鎚，士兵和爆破手改為矛旗步兵與負罐的兜帽煉金工兵。獵犬拉長並穿上軍團披布。每名鼠群成員對應一隻模型，沿用同路排程、個別生命與選取。尺寸與重建入口見[模型規格](../tools/assets/blender/enemy_slice_a/model-spec.md)。

血法師成功治療後以 0.55 遊戲秒播放 Cast，爆破手以原有兩秒前搖播放 Throw。兩者在此期間停下路點推進，結束或取消後接回原路。行走用 GPU 批次，施展時按技能時鐘採樣 GLB。Windows Godot 4.7.2 Compatibility 正式場景混兵測試、九兵 27 組 GLB／GPU 姿勢比對與 101 項單位檢視均通過。截圖位於 `.godot/test-results/enemies/slice_a/`。

## 2026-11-20 Enemy Art Slice A 第一版

九種普通敵人的 Blender 來源、GLB、GPU 衍生資產、動作週期與重建步驟見[模型規格](../tools/assets/blender/enemy_slice_a/model-spec.md)。在 [enemy_art_gallery.tscn](../tests/enemies/enemy_art_gallery.tscn) 按 F6 可同時比較。沿用 quickfeet ID 對應獵犬、原波次、尋路、模型射線拾取及共用暫停／倍速。初始工作樹已有部署 UI、商店與畫質修改；本輪未提交或推送。

Windows Godot 4.7.2 Compatibility 混兵測試在正式關卡載入測試波次、哨塔及道路，九種均生成且通過 1／2／4 倍速、暫停、朝向、高度、拾取資料與死亡清場。九種各三姿勢的 GLB／GPU 像素比對通過，單位檢視 101 項通過，258 隻混兵批次、兵種匯入與共用材質檢查通過。截圖在 `.godot/test-results/enemies/slice_a/`。最遠鏡頭沿道路縱向觀看時，小兵與狀態圖示容易互相遮擋。未跑 Web、完整十五波或效能測量。

另外執行的 startup_loading 與 scene_loading 分別有 3／2 項失敗。將九種 Troop 在測試程序中切回原外觀、用原測試重跑，得到相同的五個失敗項。前者預期開機與關卡共用預熱環境，兩場景的陰影設定不同；後者預期第一關開場可直接開波，現有教學流程在此階段鎖住開波。

## 2026-11-19 底部部署模組與雙商店入口

開始HEAD=`bc668e8`，分支`experiment/routing-sandbox`。起始只有使用者對`project.godot`的畫質設定修改，本輪保存原始bytes並核對保留，不commit／push、不動stash。改動限於手牌樣式／排列、商店入口、基地點擊的輸入分流及必要的教學／文字／測試；未改戰場美術、經濟、抽牌、建造或導航。

手牌採平行排列、原144×208／82%顯示比例及少量重疊，預設讀`deployment_background.svg`／`deployment_frame.svg`細線淺紙與輕角飾；選中強化外框，微晃縮至±0.15°。傷害／攻速／描述書籤仍用原資料與0.18秒展開，只柔化紙色及陰影，商店最右商品仍向左展開；SHOP卡面沿用原素材。

`CardShopView/Entry`為32px補給箱入口，無常駐底板；LevelHUD放在既有操作群後方，不移動時間軸、倍速、暫停，獨立main／工具場景預設右上。關閉時商品Root隱藏，不再疊牌；開啟原四商品＋刷新內容，0.18秒淡入／10px位移，關閉0.14秒淡出。Entry沿用CardButton的相機／拖放命中契約。基地由UnitInspection及CardPlacement轉給Shop.try_open_from_world，重用UnitPick的模型AABB、GPU敵人拾取及相機click／drag仲裁，單位、持牌、拖曳與階段鎖優先。所有入口共用can_open及原交易；教學焦點改到Entry，Esc在正式關卡先收回已開商店。

本次Windows Compatibility：實際繪製28項部署UI檢查通過（雙入口、同一庫存、拖曳不誤開、持牌／單位優先、暫停與事件／入口鎖、開波封鎖、連續開關不花錢／不重抽、書籤、800×600英文與1280×800繁中）；購買／刷新／售出／插牌／快速收合、拖牌、Hover書籤、相機、LevelHUD、UI Slice A108項、單位檢視101項及五步教學皆通過。截圖`.godot/test-results/deployment/`，日誌`.godot/supply_*`。Chrome release Web 同一28項通過，pageerror／console error皆0，仍有28條既有WebGL buffer警告；證據`.godot/test-results/deployment/web-result.json`。沒有執行無關大規模測試、真人自然十五波或正式發行包重匯出。

素材匯入時，editor回報無法拷貝`bin/~road_graph...dll`；沒有改DLL／安全設定，直接runtime及專用Web匯出另行驗證。部分測試快速退出仍有既有ObjectDB／Resource警告，未視為無警告。主要檔案：cards/presentation的card_view／card_hand／card_shop_view、cards/shop/card_shop、level_hud／unit_inspection、CardPlacement、TutorialDirector、卡牌場景／SVG及中英CSV。`project.godot`原調整與正式匯出設定維持原樣。

## 2026-11-19 Git 提交與推送

使用者要求提交並推送本聊天累積的 UI／敵人資訊、玩家入口放置、共用建路與新舊路口銜接、第二關東側限制、資源／測試／文件。開始HEAD=`1f097a6`，分支`experiment/routing-sandbox`；fetch後領先`origin/experiment/routing-sandbox`五筆、沒有落後，正常推送會包含先前尚未推送的Special Events及既有美術整合歷史。本次不進行新的merge／rebase、不動三份stash或其他worktree、不強制推送；下方未commit／push為此次授權前快照。

提交前核對本聊天已完成的最新驗證：Windows／Chrome Web入口及銜接各497項、事件285項、塔牌規則458項、十五波加速流程與道路預測全通過；其他UI／教學／護盾像素結果見各階段。本次Git操作不重跑未修改的遊戲測試。既有WebGL／快速退出警告與未執行真人自然十五波／正式重匯出的限制保留。`git diff --check`通過，正式project.godot／export_presets.cfg及native未修改；成品、SDK與日誌未納入提交。

## 2026-11-19 新舊路銜接與第二關東側限制

已修正生成道路的出口被永久鎖定，導致後續卡牌雖能放下，卻無法接通新、舊道路的問題。ConstructionLayout 記錄生成來源，只有玩家實際施工接觸的接點才補雙向出口；普通塔牌、事件道路卡及普通地塊共用，預覽與提交一致。不讓未施工的平行路自動合流，手動配方封口、塔／特殊地塊等障礙仍保護。未改 native 導航、候選池或分流。

LevelDefinition 新增 `expansion_blocked_goal_sides`，第二關 frontier 設2（East），列候選與提交都排除基地以東半平面，包含北／南區的東側角落；其他關卡預設0。仍由玩家直接選落點，保留只排除上次區域的規則。只修改此項指定關卡設定，其餘平衡資料保留，未 commit／push。

Windows Godot 4.7.2：497項入口／銜接／東側限制檢查全通過；原接口契約的重現距離20格、修正後4格。另已完成真渲染493項版本、道路預測／實際行程／像素回歸、十五波流程及兩次東側篩選、事件285項、塔牌編輯規則458項，全通過；最後腳本測試stderr無腳本錯誤。Chrome release Web 同一497項通過，pageerror／console error皆0；仍有92條既有WebGL buffer警告，結果 `.godot/test-results/junction/web-result.json`。`git diff --check` 通過；證據 `.godot/junction_*`，原生與正式匯出設定未修改。快速退出／匯出仍可能有原有ObjectDB／Resource警告；未執行真人十五波自然遊玩或正式發行包重匯出。

## 2026-11-19 入口改回玩家直接放置

使用者修正：移除的是北／西／南等方位按鈕，並非玩家選擇落點。已取消11月18日的系統自動選區／隨機落點，改成一次顯示全部允許區域的候選格，玩家 Hover 預覽入口與道路、左鍵點格才提交。只排除上次成功放置區域；先選南方，下次沒有南方候選，也不能直接呼叫提交繞過限制。較早區域會重新允許，原無替代候選時的防卡死回退保留。

沿用原相機 click／drag 仲裁，拖曳不放置；暫停隱藏候選並拒絕提交；等待、非法點擊不修改路網或方位記錄。建路仍使用11月18日的共用獨立路搜尋，保留原先時機、遺物→入口放置→特殊事件→準備的流程鎖、真正出兵及流量預測。無關UI與平衡資料保留，未 commit／push。

本次 Windows Godot 4.7.2 真實繪製入口476 checks／failures=[]（含直接滑鼠點擊、拖曳不誤放、南→北／上次區域排除、預覽／暫停／非法／重複點擊、真正出兵）；十五波加速清波流程 failures=0；事件285 checks／failures=[]；真實繪製道路預測與重開生命週期 failures=0。截圖 `entrance_place_south.png`／`entrance_place_north.png`、日誌 `.godot/placement_*`。Chrome release Web 同一476項通過、pageerror／console error皆0（仍有86條既有 WebGL buffer警告），證據 `.godot/test-results/placement/web-result.json`；下方11月18日自動落點的452項結果為已取代版本的歷史，不能作為這次玩家操作驗證。本次 git diff --check 通過，正式入口／匯出設定已還原；未執行十五波自然遊玩、真人觀感及正式發行包重匯出。

## 2026-11-18 UI/UX 與自動入口擴張

開始 HEAD=`1f097a6`、branch=`experiment/routing-sandbox`，起始工作目錄乾淨。本輪不 commit／push，不動三份 stash 或其他 worktree。完成護盾獨立顯示、死亡敵人資訊快照、自動方位與獨立建路、驚嘆號／Hover 文字情報、逐筆未讀 Badge、可收合遺物列與窄視窗下拉原圖示列。沿用現有 UI／文本／排程／原生導航，未改平衡 Resource；Art Slice G 素材保持原樣。規則、預設值、核心責任及測試命令見 [UI/UX 與入口](ui_ux_expansion.md)。

核心檔案：`scripts/map/tile/road_construction_search.gd`、`scripts/levels/expansion/`、`scripts/events/event_road_builder.gd`、`scripts/levels/presentation/`、`scripts/enemies/presentation/`、`scripts/relics/relic_choice.gd`、`scripts/progress/progress_page.gd` 與對應場景／雙語 CSV。SpecialEventManager 複製可變波次／群組但保留 Troop 身分，讓 inline 兵種的預測統計與實際行程一致。道路年代在擴張提交前設為下一波。

本次實際驗證（下方11月17日及更早結果為歷史）：

- PASS：Windows Compatibility 單位檢視101 checks，死亡後解除 Node 並保留快照／已擊殺／0 HP、翻譯及空白取消；護盾／無血條像素對照2,048,000像素、0差異，四邊相機重新進場與技能／效果保留。
- PASS：UI_SLICE_A 108 checks，Windows 真實繪製及 headless、Chrome release Web 均 failures=[]；涵蓋逐筆 Badge、只點擊才暫停、遺物總件數／收合／新取得不展開、800×600 原圖示列於標頭下方展開。Chrome pageerror／console error皆0，既有 WebGL buffer警告仍有52條，未宣稱沒有警告。
- PASS：Windows 自動入口452 checks，四區／只排上次／同區回退、獨立方案與受阻早合流、路長／占格／舊路保護、端點高度、原生真實出兵與配額；十五波加速清波流程、最終勝利及原始資料不變。
- PASS：Chrome release Web 自動入口同一452檢查、failures=[]，原生 WASM 真實出兵正常，pageerror／console error皆0；仍有68條既有 WebGL buffer警告。測試如既有 enemy_status 在 Web 印出 JSON 後由瀏覽器關頁，不強制呼叫引擎 quit；曾在強制 quit 後出現的 AudioContext currentTime 清理回呼不屬正常遊玩流程，本次未修改音訊引擎。
- PASS：Windows 真實繪製道路預測／Hover／固定點擊區／±10°鐘擺停頓與暫停／預測及實際行程一致／重開生命週期，failures=0；像素測試固定 Art Slice G 雲影輸入及驚嘆號動畫再比對，道路著色器未改。
- PASS：本次重跑 Special Events 284 checks；五步教學真渲染；遺物真實拖牌／獎勵點擊及800×600試驗工具；LevelHUD回歸。修正遺物試驗工具小視窗展開後底部超出8px，清單高度隨視窗縮減，正式遊戲資料不變。
- PASS：Godot import exit0、git diff --check；正式入口及匯出設定於測試匯出後還原。部分自動快速退出保留 ObjectDB／Resource 清理警告，不能當成無錯誤輸出。
- NOT RUN：十五波自然完整遊玩／平衡、真人主觀觀感驗收、正式發行包重匯出；本輪 Web 是忽略目錄中的專用測試包。未測其他不相關系統。

證據：`.godot/ux_complete_*`、`.godot/ux_verify_*`、`.godot/ux_inspection_render_final.*`、`.godot/ux_render_enemies_enemy_status.*`、`.godot/ux_latest_*`、`.godot/test-results/ux_hud/web-result.json`、`ux_expansion/web-result.json`；畫面在 `.godot/test-results/levels/` 與 `ui_slice_a/`。初期失敗已修正並重驗，不列為最終通過證據。

## 2026-11-18 Special Events Git 交付

使用者要求「更新git」，本次提交 Special Events V1 及相關資料、雙語文本、測試與文件，不 push。開始 HEAD=852bd5b、branch=experiment/routing-sandbox，工作目錄乾淨；事件變更保存在當日 main 快進前的新 stash 3ca45e0，已 apply 恢復且沒有衝突。全部三份 stash 保留，不動其他 worktree、不再合併其他分支；本輪未改既有 Art Slice G 資產。

本次恢復後實際重驗：Godot 4.7.2 import exit0，事件回歸284 checks／failures=[]、exit0，沒有腳本錯誤；快速退出仍有 ObjectDB／Resource 清理警告，未當成無警告。`git diff --check` 通過。Web／畫面／其他功能驗證沿用下方11月17日結果，本次沒有重跑；build／bin／.godot／日誌與匯出不提交。

## 2026-11-17 Special Events V1

開始 HEAD=`6c13318`、`experiment/routing-sandbox`，起始工作目錄乾淨；本輪未 commit／push、不動 stash 或其他 worktree。九事件及五張特殊卡已接入正式關卡，並新增每五波特殊事件時間軸圖示。流程在遺物、入口擴張之後串接，最終波不觸發；使用原手牌、放置、塔數值刷新、遺物取得、波次排程與正常清波發獎。新路以獨立的建造搜尋產生，仍經原 ConstructionLayout／PortalMap 提交，未改路線分流核心。固定入口增援的計數與原群組隔離，不稀釋每入口追加數量，也不改原群組的入口分配。

核心新增：scripts/events/、assets/data/events/、scenes/events/special_event_choice.tscn；核心接點：LevelSession、BuildCard／CardPlacement、TowerMap／DefenseTower、WaveSpawnGroup／WaveSpawnSchedule、WaveTimeline。event.* 共75個新中英詞條納入遊戲文本編輯器，兩份 translation 已重建；逐key核對既有詞條無變更，既有 assets/data 平衡 Resource 無變更。資料欄位、九事件明細與所有預設值見 [Special Events](special_events.md)。人工入口 `tests/events/playground.tscn`，提供九事件指定與補金幣；操作／命令見 [tests/events](../tests/events/README.md)。

本次實際驗證：

- PASS：Windows Godot 4.7.2 headless 事件回歸284 checks／failures=[]；最後版本無腳本錯誤。包含九事件兩選項、費用／生命限制、防重入、鼠群／飛翼獸／重裝兵及每入口追加、原群組入口配額隔離、實際出生／擊殺、真實新路與 native 多路分流、特殊卡預覽／旋轉／占格、藥劑一次超限、同批寶石／碎石條件、正常清波獎勵一次性、世界點選目標、5／10／最終波、同波遺物→實際入口提交→事件的順序。
- PASS：Chrome release Web、原單執行緒／GDExtension preset，同一事件回歸284 checks／failures=[]，pageerror及console error均0。既有 rotation_pivot Web 對照1148 checks／failures=0。
- PASS：既有 Windows ACT_SPAWN_EXPANSION_CHECK failures=0、ROTATION_PIVOT_CHECK 1148／0、REWARDS failures=[]。沒有執行不相關的大規模測試。
- PASS：Windows Compatibility 真渲染繁中／英文、1280×800／800×600 的事件面板，已檢視長描述與兩欄文字；截圖 `.godot/test-results/events/`。`git diff --check` 通過，正式 project.godot／export_presets.cfg 已還原且無差異。
- 保留限制：Chrome event測試有94條 WebGL INVALID_OPERATION buffer警告；沒有事件管理器的既有卡牌對照也有同類40條。現有交接已記錄此類渲染警告，本次未改引擎／渲染後端，功能通過不等同沒有警告。部分快速退出沿用 ObjectDB／Resource 清理警告；最終一次Windows284回歸的stderr為空。首次無手勢音訊仍受瀏覽器 autoplay 政策限制。
- NOT RUN：十五波自然完整遊玩／平衡、所有事件的真人拖牌與觀感驗收、正式發行包重匯出。本輪的 Web 匯出為專用測試包，放在忽略目錄 `.godot/special_events_web`。

證據：`.godot/special_final3.out`／`.err`、`.godot/verify_*`、`.godot/test-results/events/web-result.json`／`web.log`／`web-baseline.log`。先前失敗中間測試已修正，不把它們當成最終結果。


## 2026-11-09 Git 提交與推送授權

使用者要求提交並推送本聊天累積成果。開始HEAD=d0704ad，branch=experiment/routing-sandbox；fetch後追蹤分支與本地0 ahead／0 behind。origin/main更新到591c7ae，本次不合併。提交包括時間軸／入口、卡牌資訊與射程、文案／文本編輯器、Inspector塔價、遺物池與熟客優惠、選圖施工提示、Web匯出與無聲修正，以及使用者工作目錄的關卡／塔價／主題／教學／橋梁地形修改、測試與文件。CSV一筆單空白文本改為引號表示，解析值不變，用以通過尾端空白檢查。下方未commit／push是授權前快照，匯出成品、原生輸出、SDK、日誌與截圖仍在忽略目錄；兩份歷史stash不動。

本次提交前核對沿用本聊天已完成的各階段驗證，不把未執行項目當作通過：最新音訊修正desktop GAME AUDIO failures=0、Chrome正式成品實際波形與靜音／恢復failures=0，Web PCK禁止內容／必要缺失均0；先前遺物1056／0、描述306／0與商店／選圖回歸結果見各節。已知WebGL警告仍保留，未全十五波或Web完整平衡驗收。

## 2026-11-09 Web BGM／音效無聲修正

使用者回報上一版無聲，已在不開autoplay豁免的Chrome156重現：首次點擊後AudioContext=running、AudioBufferSource有start，但destination peak／RMS始終0。直接量測原Web Sample bus sends=[1,2,0]閉環；僅在診斷context重新接線即出現peak0.142，確認不是遺漏素材或Chrome尚未解鎖。GameAudio以bus_count增長取代add_bus()，避開Godot Web Sample addAt(-1)重排錯誤（https://github.com/godotengine/godot/issues/119026）。沒有改聲音音量／格式／淡化，也沒有改成Stream或多執行緒。

Godot4.7.2重新匯出exit0，PCK仍1274項，禁止內容與必要檔缺失均0。Chrome實際destination波形（透過測試專用AnalyserNode，無autoplay豁免／無生產JS補丁）：手勢前suspended／peak0；點擊後running／sends=[null,0,0]／BGM peak0.122；BGM靜音後0；隔離BGM後UI點擊peak0.156；恢復BGM peak0.142；Master靜音0、恢復peak0.188，pageerror／console error均0。Desktop GAME AUDIO failures=0。永久回歸tools/web/verify_release_audio.cjs，證據.godot/test-results/audio/web-release.json、原始壞版.godot/web-audio-before.json。舊版匯出只檢查流程而未量測聲音，是本次補強重點。

build/web已更新；交付ZIP為build/Begins-With-a-Road-Web-2026-11-09-audio-fixed.zip，原無後綴ZIP亦同步更新以免繼續交付無聲版本。完整解壓後執行StartGame.cmd，第一次點擊遊戲頁面後BGM自然播放。沿用上一節既有WebGL buffer警告與未全十五波／未音訊聽感驗證限制；未commit／push。

## 2026-11-09 Chrome Web 匯出交付

接續目前全部未提交內容（包含使用者最新波次／塔價／教學與地形設定），沒有回復或改寫遊戲數值。本次只調整 Web 匯出排除、增加 tools/web/start_game.ps1 與交付文件。SDK Emscripten 4.0.20 下載至忽略的 .godot/emsdk；native/src 與固定 godot-cpp 複製到 .godot/web-native 隔離編譯 threads=no template_release，產生 bin/road_graph.candidates.web.template_release.wasm32.nothreads.wasm。未重建 Windows DLL、未切換原 native/godot-cpp/gen。匯出使用對應 Godot4.7.2 Web GDExtension 單執行緒樣板。

正式 preset 排除測試、addons、tools、native、reports、docs、build、製作來源與 Windows 二進位，另排除舊9x9／11x11試驗場景、獨立遺物工具與卡牌編輯UI。保留 all_resources，避免漏掉正式遊戲的動態關卡／兵種／卡牌資源；catalog與catalog_data雖在tower_tile_editor目錄仍屬正式抽牌必要依賴，main.tscn也是level的共用基底，均保留。PCK稽核1274項，禁止目錄／來源類型0項、必要入口與資料缺失0項，清單 .godot/web-pack-files.txt。

輸出 build/web，ZIP為 build/Begins-With-a-Road-Web-2026-11-09.zip，約28.85MiB；遊戲PCK約22.43MiB。完整ZIP解壓後執行StartGame.cmd，以系統PowerShell啟動loopback HTTP並開Chrome，不依賴Python／Node，保留伺服器視窗；不可直接file://開HTML。包含wasm MIME、COOP／COEP／CORP，網站部署說明在輸出README.txt。所有成品／SDK／原始測試截圖留忽略目錄，未commit／push。

實際Chrome156.0.8078.80（獨立headless測試context、SwiftShader）：正式成品主選單、選圖／本局設定、教學載入、第二關載入、商店開關、第一波開場／敵人出生沿路移動、首次遭遇解鎖及進度頁模型預覽均已檢視，crossOriginIsolated=true，JavaScript/pageerror／HTTP資源錯誤0項。第二關解鎖以臨時context中的測試通關資料完成並重載，不改使用者Chrome profile／正式通關檔；早期兩次存檔fixture路徑選取錯誤已修正，非成品錯誤。圖 .godot/web-main.png、web-level.png、web-frontier.png、web-shop.png、web-combat.png及web-after-wave.png（實際為遭遇進度頁，不代表已清波）；console在.godot/web-console.log。沒有跑完十五波或驗證音訊聽感。另以Intel UHD Graphics／ANGLE Direct3D11硬體WebGL重跑同一路徑，JavaScript／HTTP錯誤仍為0，已檢視畫面與流程正常；軟體與硬體模式皆有重複buffer INVALID_OPERATION警告，最終達Chrome警告抑制上限（硬體log共257則warning）。此為已知限制，尚未定位根因，不宣稱無警告或完整遊戲驗收。匯出exit0，editor settings safe-save及退出ObjectDB環境警告仍存在。

## 2026-11-09 選圖施工提示與橋梁阻擋

MapSelection 的施工提示依使用者修正移到左側「額外事件／啟用」右側同一行，不參與原容器排版；右側起始手牌恢復原 ui.run.prototype_hint 文字，難度選項依序切換指定施工表情文字；橋梁另以不參與既有容器排版的場景節點，在說明與操作之間留白呈現未完成訊息。已解鎖橋梁的下一步只播放「未完成」紅色／水平搖晃 0.665 實際秒，結束復原；連點重啟，換圖或語言清除舊動畫，其他關卡與解鎖條件照舊。新增六個 CSV 詞條與匯入翻譯供文本編輯器修改。沒有改關卡 Resource 或戰鬥設定，未 commit／push。

新增 tests/menus/construction_notice.gd，實際 Compatibility 驗證難度三句、橋梁停頁、三字動畫／連點復原、其他關卡繼續與固定控制項座標；畫面留在 .godot/construction-options.png、construction-bridge.png。Editor import 仍有既有暫存 DLL／settings safe-save 環境錯誤，後續遊戲測試可正常載入。

## 2026-11-09 遺物抽選與熟客優惠

第三槽改為任意塔專屬，保留第二槽原有場上塔種弱關聯權重；第二／三槽都不以通用補位，專屬不足只顯示實際可取得的數量。依使用者確認，熟客優惠每局最多取得一次，取得後付費刷新三次，下一次免費，免費後重新累積，跨波次保留；失敗不計次、基礎價格不變。CardShop 統一提供實付價格給扣款與 UI，免費時零金幣也能操作，防止動畫連點與 signal 重入。資源參數與中英文描述同步更新，接續既有未提交修改，未 commit／push。

Godot 4.7.2：新增 loyalty.tscn 專項 1056 checks／0 failures（抽選唯一性與耗盡、取得上限、兩輪付三免一、跨波、失敗／暫停／空池、零金幣、重入及新局）；rewards failures=[]；descriptions 306／0；實際 Compatibility card_shop failures=0。部分快速退出仍有 ObjectDB／Resource 清理警告；editor import 曾有暫存 GDExtension DLL 複製與 settings safe-save 環境錯誤，後續正式場景測試正常。未重跑完整十五波平衡或 Web。

## 2026-11-09 Inspector 直接調整塔售價

依使用者要求，TowerDefinition.card_price 移至最前面的「商店」分組，保留原欄位名及序列化，補中文 tooltip 與非負整數 setter／changed 通知；商店從 BuildCard.from_parts 讀售價的邏輯保留。點開 assets/data/towers/ 的 .tres 即可於 Inspector「商店 → Card Price」改價；儲存並重新執行。沒有改任何實際塔價，也沒有將數值欄加入文本編輯器；接續既有未提交修改，未 commit／push。

本次 Godot4.7.2 headless 忽略目錄內專項通過：property list 確認為可編輯且可儲存的 Inspector 欄位，分組為商店；changed 通知、新卡讀取17金幣、.godot副本儲存／重載及負值歸0通過。正式塔資源未寫入測試值。快速退出仍有既有 ObjectDB／Resource 清理警告；未重跑整套遊戲／Web。

## 2026-11-08 集中遊戲文本編輯器

接續本聊天未提交成果；開始時另外已存在使用者修改的四種塔資源、inspection／settings 主題與簡化敵人路線文案，均以本輪起始內容為準，未還原。新增 addons/text_editor 主工作區，project.godot 已啟用：Godot頂部「遊戲文本」或專案→工具→遊戲文本編輯器。分類搜尋、中英多行欄、參數提示、唯讀預覽、原生Undo／Redo、未存標記、Save與Reload確認均接實際文件。只儲存翻譯CSV字串，保護命名／printf參數，保留未改列／順序／BOM／換行與引號；寫入驗證後replace、外部hash衝突拒絕覆寫。重新載入使用新文件模型，避免已捨棄的草稿繼續更新畫面。

共同表目前333筆：保留原翻譯表，移入敵人故事／路線／技能／實例資訊、時間軸與HUD／結算／卡片等玩家中英字串及主選單標題；GameText只讀翻譯，不依賴editor外掛。保留起始使用者自訂敵人原文，沒有重新套用上輪較長描述；新兵種缺少詞條仍可走Resource舊文字備援。RelicDefinition抽出description_values供工具與遊戲共用唯讀數值。語言代碼等程式設定未納入可編輯文字。工具README即操作入口。本輪未 commit／push。

本次Godot4.7.2 Windows：CSV模型347 checks／0 failures（最終加主選單標題後348），實際headless EditorPlugin11 checks／0 failures（原生Undo／Redo、Save／Reload、搜尋、參數拒絕、正式CSV未改）；實際編輯器視覺已擷取 .godot/text-editor/editor-actual.png，1280×800等效面板 .godot/text-editor/panel-preview.png 已檢視。修正BOM被Godot解碼移除後的無損保留、工具識別碼被自動翻譯、參數列初始最小高度撐開窄視窗；初期工具／測試型別與native類名衝突已修正。正常GameText執行回歸descriptions306／0、progress_page failures=[]、card_hover_note實際failures=0。測試僅寫.godot/text-editor副本，沒有向正式表格寫入測試詞。

起始120份assets/data與themes Resource逐份SHA256核對均一致，既有使用者價格／主題差異保留。部分editor啟動仍有既有editor settings safe-save環境警告；一次暫存GDExtension DLL複製失敗後後續測試正常；快速退出仍有ObjectDB／Resource清理警告。實際隱藏editor截圖等待曾卡住，已用同步force_draw完成截圖，最終功能測試不依賴GPU截圖等待。未測Web或完整十五波平衡。

## 2026-11-08 遺物數值與敵人行為文案

接續未提交修改，未 commit／push。21件遺物中英文案改為完整數值及限制／副作用，新增 RelicDefinition.localized_description() 以 Resource 參數與塔成長／部署資料填入 CSV 模板；所有正式與試驗呈現呼叫者同步，兩份翻譯重建。三選一卡片232×400、描述行距3px與14→12px適配、debug重抽貼實際底緣；語言切換原地更新文字，保留焦點／選取。更正舊右舷集中倍數、冰霜單次減速與爆炸友傷對象。

敵人進度加入由 Troop 設定推導的具體路線行為（避火力、迎火力、跟隨主力道路、接近塔群、最新路、最短路、同群共路與多路分流），共同註明開波後不臨時換路，不講搜尋演算法。特殊能力 describe 改讀資源的距離／時間／數量，補飛行攔截與首領終點規則。只改文字與排版，不改 Resource 數值、技能執行／路線計算或獎勵抽選。

本次 Windows Godot 4.7.2 Compatibility：descriptions 實際306 checks／failures=0，涵蓋21遺物中英模板無殘留、動態參數、800×600全部三選一卡片與描述不越界、敵人行為、進度頁畫面；progress_page headless failures=[]、rewards headless failures=[]。已檢視三選一 zh_TW／en 批次3／18與 bomber／scout／assembled_cannon 進度截圖，檔案 .godot/test-results/relics/descriptions_*、progress_*。初版排版插入縮排錯誤已修正，數值格式移除多餘 .0；測試不再假設每個原始參數必須原樣顯示（如穿透半寬改顯示完整寬度）。快速退出的既有 ObjectDB／Resource 清理警告保留；未跑Web與整場平衡。最後進度截圖使用白底還原正式頁面的呈現背景。

## 2026-11-08 最右商品左展開與文字排版

接續未提交修改，未 commit／push。商店最右側尚未售出的防禦塔商品改貼左緣向左展開，三張貼片右端對齊，避免整組向內收遮住該卡；以實際商品位置挑最右側，不包含刷新牌，售出後會自動更新。其餘手牌／商品維持右側。六塔中英描述在 CSV 加入語意換行，迫擊砲改為地面範圍傷害、移除可能落空；十字火力移除波次旋轉；舷炮改為側舷對兩側敵人傷害。兩份翻譯重新匯入。單行超寬時以字型實際字寬從14／15px逐級縮到最小12px，描述高度自適應。

本次 Windows Godot 4.7.2 Compatibility 實際 card_hover_note failures=0：右側一般貼合、最右商品左側貼合／卡面不遮擋、中英與800×600、既有買不起／暫停／收店檢查通過。新增六塔兩語逐行字寬／新版三段文案檢查。已檢視 hover_note_rightmost_left.png、hover_note_small_en.png；其餘截圖在 .godot/test-results/cards。Editor import 無腳本／CSV解析錯誤，仍有既有 editor settings safe-save 環境警告。未重跑戰鬥／Web。

## 2026-11-08 三張右側便利貼（最新）

依使用者修正，原單張左側紙條改為三張貼住卡牌右緣的橫長便利貼，依序向右展開；僅傷害／攻速／描述，描述貼較大，移除名稱／射程／基礎數值標題。使用 Visuals transform 跟隨卡面角度與搖動，左邊重疊5px；螢幕右緣不足時整組向內收、與卡牌保持重疊貼合。仍共用單一 CanvasLayer、不攔輸入，數據來源、射程呈現風格與隱藏條件不變。未 commit／push。

本次 Windows Godot 4.7.2 Compatibility 實際 card_hover_note failures=0：三貼數量與右側貼合、描述較大、純三項內容、中英／800×600、未足額商店卡、暫停與收店、透明輸入皆通過。已檢視更新的 hover_note_hand／shop／small_en.png。僅改呈現場景、腳本與其測試／文件，沿用前輪通過的拖牌與單位檢視證據，未重跑戰鬥／Web。下節單張左側與上方備援樣式已由本節取代。

## 2026-11-08 卡牌 hover 紙條與射程樣式

接續本聊天未提交的時間軸／入口修改，未 commit／push。新增 CardHoverNote 單一共用 CanvasLayer、獨立場景及 card_combat_info 純資料格式化。手牌／商店沿用原 hover index，紙條於左側展開，左邊不足移上方，買不起的卡也可查看。顯示整數基礎傷害、攻速分級、射程類型及中英說明，兵營讀士兵數據。描述沿用翻譯 CSV，哨塔改為使用者提供的攻擊方式；新增 card.info.* 並重建兩語翻譯。只讀來源／改變時更新文字，不改塔數值或卡片 hit area。依使用者選擇，射程只統一顯示風格：放置預覽與單位檢視共用 range_appearance 的綠色色面、輪廓與 0.025 線寬；原格域／圓形／砲口膠囊及兵營道路裁切保持真實規則。

本次 Windows Godot 4.7.2 Compatibility：card_hover_note 實際渲染 failures=0（六塔資源數據、哨塔例子、真實手牌／商店 hover、買不起仍可檢視、語言切換、暫停、上方備援、左展開、800×600 英文與不攔輸入）；card_drag_placement 實際渲染 failures=0；unit_inspection 實際 97 checks／failures=0，兩回歸 stderr 空白。已檢視 .godot/test-results/cards/hover_note_hand／shop／en／small_en.png。初輪測試 fixture 的 typed Array／舊 API 呼叫已修正；並行多個實際視窗令紙條依失焦規則隱藏，故紙條以單視窗重新驗證通過，未關閉失焦守衛。Editor import 沒有腳本解析錯誤，仍有環境 editor settings safe-save 警告；未測 Web 與全十五波平衡。另啟動舊獨立 card_preview 場景時，停在等待 PortalMap 非空 plan 的既有無上限迴圈，未取得結果後已停止，不列為通過；本輪正式關卡的拖牌／單位射程回歸如上。

## 2026-11-08 時間軸前後事件與 ACT 分隔線追修

接續未提交修改；未 commit／push。固定五格改為過去一個／當前／未來三個，黑點固定第二格，開場左格留空；沿用左滑、16% 微縮放及暫停凍結。遺物／入口不再以圓點附帶上方圖示呈現，改為軌道上獨立圖示；各波次／遺物／入口加簡短名稱，順序仍為完成波次→遺物→入口→下一波。ACT 垂直分隔線恢復在前一 ACT 的最後事件與下一 ACT 第一波之間，隨時間軸滑動，不取代波次或占事件格。

本次 Windows Godot 4.7.2 Compatibility：ui_scene_templates 實際渲染 failures=0，新增開場左格空白、第二格固定黑點、上一波／上一遺物／上一入口保留、獨立事件圖示、ACT 分界位置檢查；原固定寬度／左滑／縮放／重用節點／暫停測試保持通過。wave_expansion headless failures=0、UI Slice A HUD headless 96 項 failures=[]。已檢視 timeline_scroll_midpoint.png 與 timeline_history_events.png（.godot/test-results/levels）。快速退出仍有既有 Resource 清理警告；未重跑 Web／平衡。下節的第一格當前與右四格布局由本節取代。

## 2026-11-08 固定五事件時間軸追加

依使用者追加保留 ACT，改成固定 360px、五事件視窗。黑點固定第一格、最多放大 16% 回復，波次／遺物／入口向左滑，舊累積填色隱藏。開波仍用 1 秒 ease-in-out＋0.5 秒停留；遺物／入口左滑 0.35 實際秒，暫停凍結，不鎖操作。ACT 標題跟隨目前事件所屬 ACT。HUD 以時間軸為中央固定配置，遺物增長不移動黑點。marker 重用六個（五格加裁切中的入場節點），結尾只顯示剩餘事件。仍未 commit／push。

本輪 Windows Godot 4.7.2 Compatibility：ui_scene_templates 實際渲染 failures=0（固定黑點、左滑／16% 縮放、ACT 切換、五事件、節點重用、固定寬度、取得遺物後螢幕位置及暫停／恢復）；wave_expansion 實際渲染 failures=0，保持第二關第 5／10 波入口與第 15 波勝利；UI Slice A HUD headless／rendered 各 96 項、failures=[]；level_flow headless failures=0。已檢視 .godot/test-results/levels/timeline_scroll_midpoint.png 與新的 wave_expansion_timeline.png。沿用既有 UID 備援／快速退出清理警告；未測 Web／正式十五波平衡。下節全展開樣式已由本節取代。

## 2026-11-08 第二關每五波新增入口

本輪起始工作區乾淨，未 commit／push。保留舊兩階段 SpawnExpansion，新增 LevelDefinition.expansion_wave_interval 與共用 expands_after；Frontier 設為 5，完成第 5、10 波後觸發，第 15 波直接勝利。0 仍使用 ACT 個別旗標；遺物發放不變。時間軸保留全部波次圓點，遺物與入口各自插入獨立節點，入口為門形加號及雙語 tooltip；同波先遺物後入口，準備期進度包含已完成事件。

驗證：Windows Godot 4.7.2 Compatibility，新增 wave_expansion 在 headless 與實際渲染均 failures=0（保留正式地形／五 ACT 十五波，縮短敵軍編成以測流程）；確認兩次實際入口提交、後續敵人從全部入口出生、建造／開波鎖定與最終勝利。舊 act_spawn_expansion、level_flow headless failures=0；UI Slice A HUD 96 項／failures=[]。新增測試另涵蓋遺物與入口同波依序排列、最終遺物及入口 tooltip。已檢視 .godot/test-results/levels/wave_expansion_timeline.png。仍有既有 tutorial UID 文字路徑備援及快速退出 ObjectDB／Resource 清理警告。未做正式十五波平衡、Web 或效能測試。測試 user:// 透過 APPDATA 指至忽略的 .godot/test-appdata，未改正式存檔。

## 2026-11-08 最新 main 合併

本次從 bf3ed4b 的既有衝突開始，先完成 d52329e 的 Merge Commit 24c0712，再整合 fetch 後 origin/main e1100ed。使用者明確選擇「採用 main 最新介面與規則，保留 Sandbox 新增音效／教學／單位檢視」。保留擊殺金幣、旋轉放置及教學慶祝；時間線、進度頁、尋路與敵人技能採用 main。

衝突整合：CSV 保留教學多行文案並接入新增按鈕；兩個二進位翻譯由 Godot CSV 匯入重建。RunStatus 場景與程式保留輕量結算／音效／碎紙，加入返回主選單、普通下一關及 ResultLayer 分層；教學繼續仍進選圖頁。LevelSession 保留完整結算清理；TutorialDirector 保留聚焦框初始化。systems 合併新版時間線與音量說明；tower_integration 同時保留新版砲管／弩砲／交叉火力斷言與 Sandbox 射擊音效檢查。相關呼叫者同步新結算節點路徑。

相容修正：單位資訊讀 Enemy 的 base_damage／damage_reduction 快照，舷炮射程依各砲口膠囊聯集顯示。盾衛英文移除已不適用的固定 25% 減傷。音訊程式與合併前一致；舊音訊測試仍假設 click=0.55，已依實際已提交設定更新為 click=0.11、hover=0.1375。

驗證（本次 Windows Godot 4.7.2 Compatibility）：editor import 無解析／資源錯誤；原生 Windows Debug、Release 重建成功。實際畫面 unit_inspection 97 項、coin_feedback 29 項、HUD 96 項、game_audio、tutorial/intro、tutorial/completion_flow 全部通過；教學 800×600 英文結算截圖無溢出。pause_menu、ui_scene_templates、level_flow、result_actions、road_traffic、synergy/routing（272）、synergy/combat（60）、tower_integration（84 組配置／旋轉）、progress_page 邏輯斷言通過。synergy/visuals 顯示 failures=[]；此場景設計為持續展示，檢查後手動停止。

限制：部分快速退出測試仍報 4 ObjectDB／2 resources 未釋放（含 progress_page），level_flow 為 9／4；不宣稱無警告。level_flow 另報 tutorial 引用 UID 快取未命中並改用有效文字路徑；已核對來源／引用 UID 相同，正式教學實際載入與流程通過，未任意改動有效資源 ID。未重跑十五波平衡、Web 匯出／瀏覽器與完整效能基準。日誌、截圖及稽核保存在忽略的 .godot/merge-2026-11-08 與 .godot/test-results，不提交。

初始工作目錄／index 已逐檔比對原始合併樹，無額外未提交工作；只有兩份歷史 stash（60a9224、d884400），本次無新 stash，不重複套用、不刪除。此次只完成 Merge Commit，不 push。

Git 交付（2026-11-08）：使用者以「git更新並push到遠端」授權提交以下擊殺金幣、旋轉硬幣、音量及完整單位檢視／膠囊精簡的累積成果、資源、測試與文件，正常推送 origin/experiment/routing-sandbox。開始 HEAD f0284da，fetch 後與追蹤分支同步；不合併其他分支、不動 stash／其他 worktree，不強制推送。下方未 commit／push 為當時實作紀錄；本次整理核對差異與最後測試紀錄，不宣稱重新跑整套測試。

## 2026-11-08 檢視面板精簡追加

依使用者改為更小、更扁的半透明膠囊：最大寬 540、標題 17px、圖示 18px、內距 28／9px、行距 4px；敵人標籤併入標題，移除關閉提示列、塔攻擊類型列與重複 traits、自訂射程不再顯示「標示格域」。保留實際數值、AOE／減速、駐軍與已生效加成；盾衛只保留一次減傷，去掉優先級／距離／出生順序等選敵內部描述。射程改明顯綠色填色／細邊，幾何不變。

底部位置優先在手牌右側保持低位，放不下才移到手牌上方；戰鬥保持底部中央。所報「塔旁面板」為舊 TowerHover 懸停／升級泡泡與新面板共存，正式關卡有 UnitInspection 時停用舊泡泡，獨立工具保留。Godot 4.7.2 Compatibility 實際 unit_inspection 90 checks／0 failures、stderr 空白，新增高度／寬度、行數與重複內容、盾衛文字、綠色範圍、舊泡泡不顯示斷言；更新中英截圖已檢視。日誌 `.godot/inspect-compact-final.out`／`.err`。Web 未測，未 commit／push。

## 2026-11-08 戰場單位檢視

沿用先前未提交的金幣／音量修改，沒有 commit／push。新增 UnitInspection 共用場景、選取／取消與清理、底部即時資訊、純模型射線拾取與單選範圍模組；LevelSession 初始化、LevelHUD 的 Esc 優先處理、EnemyMultiMesh 只新增呈現查詢。沒有修改塔／敵人／關卡 Resource 的數值、戰鬥／導航／經濟規則。教學 PRACTICE 前保留原操作優先；暫停、卡牌、商店、載入及結算整合見 systems「戰場單位檢視」。

本次 Windows Godot 4.7.2 Compatibility 實際 unit_inspection：83 checks／failures=0，stderr 空白。真實點塔／點敵人、六種塔、升級／加成、方向／多格攻擊原點、兵營道路可達區、即時血盾／主堡傷害、移動、空白／Esc、UI 不穿透、持牌優先、拖鏡不選取、移除清理、重疊深度、穩定資料不重建與小視窗英文通過；sentry／mortar／enemy／enemy_small_en 截圖已檢視。實際 camera_orbit、pause_menu（含重新開始）、card_drag_placement 全部 failures=0，stderr 空白。Headless level_flow、tutorial/intro failures=0；快速退出有此前已知音訊 Resource 清理警告。日誌 `.godot/inspect-*.out`／`.err`。

初輪解析型別、測試塔 footprint fixture 及包圍盒取樣問題已修正；測試直接刪除 TowerMap 登錄塔會破壞原系統持有關係，改用真實 remove_tower，另保留敵人外部移除案例。空範圍避免提交零頂點 ImmediateMesh。首次 editor import 的原生暫存 DLL 複製失敗，後續實際專項與回歸可正常載入原生擴充。編輯器只重排塔 Resource／Theme 的序列化內容，逐區段比對資料一致後恢復原格式，沒有保留無關資源差異。

Web 匯出／瀏覽器未驗證：本機有 4.7.2 樣板，但 bin/ 缺少路網 Web wasm，不能將桌面 PASS 當成 Web PASS。本輪只使用既有 Compatibility UI／ImmediateMesh／CPU 射線與 Tween，不新增平台依賴。拾取為各可見模型的 AABB，並非逐三角形精準選取；全十五波及性能基準未重跑。

## 2026-11-08 音量與單枚硬幣追加

本次將 CLICK_GAIN 降至 0.55、VICTORY_GAIN 提至 0.8；所有一般音效基礎增益集中至 EFFECT_GAINS，hover 保留點擊音量的 25%。Popup 移除數字與舊疊幣圖示，改為 16px 金色圓片 SVG，上升時繞中心垂直直徑翻轉一圈；合併／上限／收益規則保留。已在 systems 補個別音檔與遊戲內 bus 音量的修改說明。Godot 4.7.2 Compatibility 實際專項 29 checks／0 failures，音訊專項 failures=0，兩者 stderr 空白；已檢視更新截圖。Web 未重測，未 commit／push。

## 2026-11-08 擊殺金幣 Popup

開始 HEAD f0284da、experiment/routing-sandbox，工作區乾淨；本輪未 commit／push。使用者確認每隻擊殺新增 1 金幣，保留原清波獎勵。LevelSession 沿用 Shop.grant_gold，新增正數入帳 signal 通知 HUD；純呈現層不補發金幣。新增六個重用 Popup 範本、0.25 秒／70px 合併、0.6 秒上浮淡出、HUD 限頻縮放及指定 gain_gold.mp3 副本。音效使用 Combat 音量，單聲道、不疊音、暫停／離場處理；細節見 systems 的擊殺金幣章節。

本次 Godot 4.7.2 Compatibility：專項 headless 初版 23 checks／0 failures，最終實際渲染 27 checks／0 failures、stderr 空白；截圖 `.godot/test-results/levels/coin_popup.png` 已檢視。涵蓋真實二十隻死亡與清波收益、重複傷害防重複入帳、合併與上限、邊界、鏡頭平移縮放、暫停、四倍速、HUD 及音效節流。初次 render 測試因截圖慢幀跨過短生命、相機控制器覆寫測試位移而失敗；將截圖獨立於生命時序並停用測試相機控制後通過，未放寬正式條件。首次音檔尚未匯入造成 preload 報錯，匯入後重查無錯。

本次 headless 回歸：level_flow、tutorial/intro、game_audio 全部 failures=0；level_flow 的預期收益更新為原清波獎勵加每波測試的一次擊殺。前兩者快速關閉仍有既有音訊 mixer／Resource 清理警告，audio 與最終實際 Popup 專項無警告。日誌 `.godot/coin-*.out`／`.err`。未執行 Web 匯出／瀏覽器、全十五波平衡或效能基準；本次新增擊殺收入會提高可用金幣，尚未重新平衡。

## 2026-11-08 教學體驗優化

Git 交付：使用者以「git更新 並 push到遠端」授權將本節教學流程、精確焦點框、輕量結算、勝利音效與向外彩帶，以及所有相關素材／測試／文件提交並正常推送 origin/experiment/routing-sandbox。開始 HEAD 4a61359，fetch 後與追蹤分支同步；本節下方未 commit／push 為各實作當時快照。提交整理沿用已完成的實測並核對 staged diff，不宣稱重新執行整套測試；.godot/ 臨時音訊探測器、日誌與截圖不提交。

最新彩帶方向：使用者要求向左右外側噴發，保持碎片尺寸，將水平速度改為 100–210 px/s、阻尼 0.9，增加距離與散度；仍各 12 片、1.4 秒內清除，中央文字與按鈕保持排除區。音訊無聲已由使用者確認是 Discord 語音影響、目前正常，因此未改動音訊邏輯或音量；排查時另外用實際混音 PCM 測過正式 boot → 選單 → 關卡準備 → 號角 → 勝利 → BGM，所有段落都有非零訊號，臨時探測器與原始記錄留在 .godot/。本輪未 commit／push。

最新比例／勝利慶祝：教學標註整體縮小 10%。RunStatus 勝利時只觸發一次 VictoryConfetti（UI 畫布繪製，左右各 12 片低彩度紙片，0.08／0.13 秒延遲、1.4 實際秒內清空，避開中央文字／按鈕），不生成砲具或 3D 道具；失敗不觸發。使用 Downloads 指定 victory.mp3 原檔副本，BGM bus／基礎增益 0.5；出現結算先淡掉原 BGM，約 3.918 秒音效自然結束後才接回平時 BGM，重玩／離場取消 pending 接歌。同次 finish 重入不重播。Native game_audio、實際 completion_flow（等待原音檔自然完成後恢復 BGM）與 defeat_input 通過；intro 新增 24 片、排除文字區、重入不重播與自動清理斷言亦通過。已檢視縮小教學與勝利碎片峰值截圖 05_victory_burst.png；發牌測試原以三個 GUI frame 後的到達狀態斷言，並行 GPU 載入可能已跑完動畫，改在既有 cards_changed 訊號當下驗證三牌淡入初態，保持原動畫要求。未 commit／push，Web 未測。

最新美術方向覆蓋下方矩形框版本：教學改單側細線、低透明度向右淡出的資訊標註，加 01 / 05 小標、操作標題與快捷鍵層級；原說明／步驟／限制保留。結算移除米色圓角窗與實心按鈕，採中央主選單徽記＋勝敗主標＋三欄統計與文字操作，教學完成內容／兩個操作仍是同一中央內容群組。白色徑向柔罩保留背景與雲海，勝敗以文字與金／暖灰紅線色區別，實際時間快速淡入。Godot Compatibility 的 intro、completion_flow 與實際行走至漏敵敗北／重新開始的 defeat_input 均通過；已檢視中文教學、勝利、800×600 英文與一般失敗截圖。defeat_input 舊回歸點擊整個開波容器中心、且仍假設重玩會丟棄所選 Level override，修正為實際 Title 命中與既有保留選中 Resource 的契約後通過，沒有改遊戲規則。未 commit／push，Web 未測。

最新追修：重玩／繼續改放在勝利結算 Panel 內的 TutorialActions，移除畫面底部獨立按鈕與 Footer 漸層。焦點框改追蹤卡面 Visuals 實際四角，包含扇形轉角與搖動，以來源／目標 CanvasLayer 變換轉為焦點層局部座標；暗罩使用同一四邊形半平面裁切，避免軸向包圍框造成的偏移，繪製時重取最終布局／動畫變換。收斂後留白約 3–5 px。中英文教學與完成文案改以 CSV 引號多行按語意預先換行；實際各步提示行數沒有額外半句自動折行。新增 focus_geometry 跨 CanvasLayer／縮放／旋轉四角對齊與暗罩不重覆覆蓋回歸通過；intro 與 completion_flow 實際渲染再次通過，800×600 英文與中文結算、兩按鈕在框內截圖均已檢視。本輪仍未 commit／push。

開始 branch experiment/routing-sandbox／HEAD 4a61359，工作區乾淨。本輪未 commit／push。完成無牌鏡頭練習、第二步三牌依序飛入左下角、教學目標的半透明脈動材質、獨立挖孔暗罩與收斂／脈動／淡出焦點框，以及讓玩家自行開店。第三波不選遺物、直接完成並保存通關；原完成提示移至共用勝利結算，下方按鈕可重玩本關或白色轉場至第二關選擇戰場頁（單次選圖 ID handoff，未直接開戰）。現有相機／放置／商店交易權威不代操作。

已完成 Godot 4.7.2 Compatibility 真實渲染：tutorial/intro（全三波、發牌、半透明 pulse、焦點收縮、手動開店、完整操作與無遺物通關）、tutorial/completion_flow（實際點擊重玩與繼續第二關）、menus/main_menu（含9次白色過渡與設定／進關／返回），全部通過；headless balance/rules 67 項通過，確認普通十五波與四次遺物流程。代表截圖在 .godot/test-results/tutorial/，已檢視發牌、焦點暗罩、放置指示、結算與第二關選圖。Headless balance 快速結束有既有音訊 Resource 清理警告。Web／真人長局未測；完成流程測試以直接觸發勝利隔離兩個按鈕，全三波流程另由 intro 驗證。初次 completion_flow 腳本的型別／autoload 參照編譯錯誤已修正後通過。

## 2026-11-08 完整塔體中心旋轉

Git 交付：使用者以「git更新並push到遠端」授權將本節旋轉／異種重疊成果提交並正常推送 origin/experiment/routing-sandbox，連同先前本機音訊提交 6163ba8 一起交付。開始 HEAD 6163ba8；fetch 後領先追蹤分支 1 筆、無落後，未合併 origin/main 新更新。本節下方未 commit／push 為各實作當時快照；提交整理沿用已完成的測試並核對 staged diff，不宣稱整套重測。

追加異種塔重疊：只對相同 TowerDefinition 顯示升級預覽並取消游標旋轉補償；不同種維持所持牌完整預覽與一般碰撞錯誤。權威 validate／place／construction_plan 與批次草稿預覽同步使用依卡牌塔種過濾的 upgrade_target，防止顯示與提交規則分歧。最終實際 rotation_pivot 1148 checks／failures=0，stderr 空白；已檢視異種模型重疊但仍保留紅色地塊與原卡射程的截圖。本項未 commit／push。

開始 HEAD 6163ba8，工作區乾淨；本輪未 commit／push。新增 BuildCard 的旋轉原點補償與 CardPlacement 共用游標取格，讓正式選牌／拖牌繞整個塔占格包圍框中心轉動，2×2 迫擊砲／交叉火力四方向保留同組格子，道路跟隨轉向。採起始方向的絕對補償，矩形半格情況作最近整格吸附，無累積漂移；升級仍命中游標下原塔。直接放置 API、教學資料／hologram、已建塔及獨立批次預擺旋轉保持原資料座標契約。

本次 Godot 4.7.2 Compatibility：rotation_pivot 1132 checks／failures=0，實際 R／右鍵／拖放／旋轉後升級皆通過；tutorial/intro、camera_orbit、card_drag_placement 實際渲染回歸通過。已檢視迫擊砲／交叉火力四方向預覽代表截圖。專項早期測試 fixture 曾因未指定 typed Array 及主 viewport 合成滑鼠位置不同而失敗，改以既有測試的 SubViewport 方式後通過；實際渲染快速退出曾出現前輪已知音訊 Resource 清理警告，專項清理改等待 mixer 後，最終 headless 1132 checks／failures=0 且 stderr 空白。Web 未測，未重新執行與此變更無關的整套戰鬥／導航回歸。

## 2026-11-07 背景音樂與音量設定

Git 更新：使用者以「git更新」授權將本節累積成果提交於 experiment/routing-sandbox（提交前 HEAD e5088df），不 push。本節下方各次實作的「未 commit／push」為當時快照，本次一併納入提交；其測試結果沿用已完成的實測，提交整理只重查差異及 git diff --check，不宣稱重新執行整套測試。

最新 BGM 格式替換：使用 Downloads 指定的 bgm_default.ogg／bgm_battle.ogg，複製至 assets/audio/music/ 並更新 GameAudio 引用，移除舊 MP3 副本及其 .import。原生 loop=false，保留 BGM 基礎增益、設定滑桿、號角與所有淡化時序。OGG 匯入無錯誤，Compatibility 實際 game_audio failures=0（包含兩曲 OggVorbis 類型、解碼、循環重疊與開波／結束切換）；未 commit／push。

新增哨塔攻擊聲：程序合成 `assets/audio/towers/sentry_shot.wav`（0.22 秒弓弦／破風），重建腳本 `tools/assets/build_sentry_shot.gd`；integrated/sentry.tscn 指定匯出的 shot_sound，沿用真實射擊事件與 Combat 音量。Godot 4.7.2 Compatibility 實際 tower_integration：84 次配置／旋轉、所有塔事件及哨塔開火時的音檔／bus 斷言通過，failures=[]、stderr 空白。未修改原攻速／傷害，未 commit／push；Web 與真人主觀混音未測。

新增 hover 音效：assets/audio/ui/hover.mp3（按鈕）與 card_hover.mp3（手牌、展開商店、遺物卡），播放增益均為 click 的 25%，走 Master。音訊專項 headless 與實際 card_drag_placement 回歸均 failures=0，涵蓋種類分流、低增益、停用按鈕靜音與同卡移動不重播。快速關閉仍可能出現前述 mixer Resource 清理警告，非斷言失敗。


本次追加（依使用者澄清修正）：全部 BGM 播放基礎增益 50%、滑桿預設恢復 50%、號角增益 50%，回平時音樂為 4 秒 smoothstep 交叉淡化。新增 Downloads 指定的 click／placement／wrong_placement 原檔副本，按鈕由 BaseButton.pressed 統一觸發、放置依提交結果觸發；非法放置只短亮紅色格面 0.4 秒。新增回歸斷言驗證預設音量、4 秒包絡、按鈕聲、成功／失敗放置聲、拒絕不消耗卡與紅色閃亮恢復。game_audio headless、card_drag_placement 實際 Compatibility 均 failures=0；已檢視 invalid_ground_before／flash 截圖，地塊區域 812 像素有明顯變化（RGB 差值總和 >10），效果不擴散至其他格色。首次新增音檔匯入前 preload 暫時報錯，素材匯入完成後測試可載入；Web 與主觀混音尚未驗證。


本輪使用使用者指定的三份原型音檔，在 assets/audio/music/ 保存獨立副本；新增 GameAudio Autoload、正式開波／收尾／離場接線、射擊 Combat bus 及共用設定頁三個百分比滑桿。開波號角一次、戰鬥結束不播號角；音樂淡化與雙 player 循環銜接以實際時間執行，跨場景保留音樂與音量。音量設定不跨次啟動保存。完整行為與測試入口見 systems.md「設定頁面」。沒有 commit／push。

本輪 Godot 4.7.2：隔離 APPDATA／LOCALAPPDATA 的 headless editor import 無錯誤；game_audio headless 與 Compatibility 實際渲染均 failures=0；既有 level_flow headless、pause_menu 實際渲染均 failures=0。音效設定截圖 .godot/audio-settings.png 已檢視，三滑桿及百分比沒有重疊。level_flow 快速關閉時有音訊播放 Resource 的清理警告；音訊專項在刪除播放器後等待 mixer 收尾，及 pause_menu 正常重玩／結束皆無此警告。主觀混音平衡、Web 匯出與瀏覽器使用者手勢音訊解鎖未測。原型專案未修改。


## 2026-11-07 本次 main → routing-sandbox 整合

以 Sandbox `d85f60b` 為基礎完成既有 `origin/main`／`MERGE_HEAD=6141d51` 合併。授權包含 Merge Commit，不 push。以下為本次紀錄；後續兩個分支的歷史紀錄不代表現況或本次重測結果。

合併前以 `git merge-tree` 重建同一對父提交，再逐檔比對 index 與工作目錄：兩者完全一致，沒有額外本地未提交差異。使用者確認可能沒有建立新 stash；清單只有 11 月 3 日 `60a9224`（此前已恢復）及 10 月 24 日 `d884400`。本次不重新 apply 舊 stash，兩份均保留，沒有把 stash 內容加入 Merge Commit。

衝突處理（實際 14 檔）：

- `AGENTS.md`、`README.md`、`docs/HANDOFF.md`、`docs/phase4.md`、`docs/systems.md`：整合兩邊有效設計與分支歷史，修正目前入口、圖鑑／進度頁、遺物列、倍速及測試敘述。
- `scenes/enemies/components/enemy_intelligence.tscn`、`scripts/enemies/presentation/enemy_intelligence.gd`：保留 Sandbox 較完整的通知、持久解鎖、閱讀佇列及靜態模型預覽；恢復原 `.gd.uid` 與 LevelSession 初始化，採 main 的新版圖示色。
- `scenes/relics/relic_choice.tscn`、`scripts/relics/relic_choice.gd`：頂列聚合份數與詳情保留，納入 main 的新版卡片、圖示／使用情境、全畫面 Backdrop、20px 間距及 Debug 重抽。左下獨立 inventory 元件保留給工具，正式關卡不顯示重複兩列。
- `scripts/levels/presentation/level_hud.gd`：保留集中頂列、緊湊時間線及檢視暫停擁有權；增加進度頁與 Tab／Esc，維持 Sandbox 1／2／4 倍。進度、設定及圖鑑／遺物詳情互斥，暫停選單共六項。
- `tests/levels/level_flow.gd`、`tests/levels/pause_menu.gd`、`tests/relics/input.gd`、`tests/synergy/input.gd`：依整合後介面保留兩邊階段鎖定、實際輸入、tooltip、遺物數量與手牌獨立性斷言。

跨檔案補強：六種敵人新 ID 加上 v1 codex 舊 ID 映射，圖鑑文字改用新 ID；進度頁敵人與原圖鑑共用遭遇解鎖規則。教學三波／前置關卡、五 ACT Frontier、四塔商店、交通 API、戰鬥、道路及 main 的新版素材／左右鍵鏡頭／載入預熱修改保留。資源引用掃描未發現執行期遺失檔案；列出的其他路徑是測試生成檔及離線工具輸出。

本次 Godot 4.7.2、Windows Compatibility 驗證（隔離 APPDATA／LOCALAPPDATA，不改玩家存檔）：

- Headless editor import：無錯誤，CSV 翻譯重匯入後二進位內容與合併來源一致。
- Headless：UI Slice A 104 項（當時版本）、tutorial/intro、progress_page、level_flow、relics/rewards、level_catalog、card_names、troop_resources、relics/mechanisms 114 項、traffic/integration 100 項、synergy/routing 357 項，全部通過。
- 實際渲染：最終 UI Slice A 108 項、level_hud、pause_menu（含重新開始）、pause_navigation（含血條像素）、camera_orbit、relics/input、synergy/input 67 項、tutorial/intro、main_menu，全部通過。頂列、圖鑑／遺物代表截圖已檢視。
- 初輪 UI 時間線測試在 deferred hover 啟動 tween 前取樣，補 GUI frame 同步後通過；pause_navigation 原有立即出生假設造成空陣列，改成獨立 Resource 的 start_tick=0 fixture 後通過。沒有修改正式波次或刪除功能來通過測試。

日誌與比對證據在 `.godot/merge-2026-11-07/`，截圖在 `.godot/test-results/`。未執行完整十五波平衡、Web 匯出／瀏覽器、release、效能或真人驗收，不以此次 Windows 回歸推論這些結果。

## Sandbox 歷史紀錄（合併前）

## 最新 Git 更新授權：2026-11-06

使用者要求「git更新並push到雲端」，授權提交本輪 UI Slice A、頂列／時間線與集中置中成果、資源、相關測試及文件，正常推送 origin/experiment/routing-sandbox。開始 HEAD 3f692fe，fetch 後本分支與遠端同步；origin/main 的新增提交未合併。本次沿用剛完成的 headless96／rendered99 及相關流程／時間線回歸，不另重跑遊戲測試；提交前核對 staged diff --check。測試log／截圖仍留在忽略的 .godot/。下方未commit／push為本次授權前的階段快照。不改main worktree、不做merge／rebase／reset／clean或強制推送。

## 最新 UI 布局：集中置中與同步位移，2026-11-06

沿用未提交成果，整組資訊依可見項目置中，固定16px間距；時間線展開／收合的0.18秒動畫同步帶動兩側圖標移動，不再貼齊畫面兩端，空遺物／無通知不保留固定槽。保留所有節點引用、tooltip、通知與暫停行為。headless整合96／rendered99、rendered level_flow／ui_scene_templates均failures0；日誌 .godot/ui-centered-*.log，截圖原目錄已更新並檢視。未commit／push，Web／長局未測。
## 最新 UI 追修：頂列與時間線，2026-11-06

沿用下節全部未提交成果。防線改盾牌圖示＋數值，與金幣／遺物／時間線／敵軍未讀通知／加速及暫停放在同一頂列；補上各項 hover 資訊。緊湊未來波次改空心圈、移除其底部細進度條；兩模式依 ACT 加雙菱形遺物節點（Frontier四次，自訂最終獎勵旗標保留）。未改戰鬥、導航或十五波流程。

本輪 headless整合92／Compatibility rendered95，failures0；rendered level_flow／ui_scene_templates／pause_menu亦各0。實際頂列、空心圈、兩模式遺物及hover截圖已檢視，日誌 .godot/ui-topbar-*.log，截圖仍在 .godot/test-results/ui_slice_a/（覆蓋為最新版本，新增health_tooltip／relic_node_tooltip／relic_milestone_active）。Web／完整15波／真人未測，user://環境限制同下節。未commit／push。細節見 [UI Slice A](ui_slice_a.md)。
## 最新 UI：Slice A，2026-11-06

起始 branch experiment/routing-sandbox／HEAD 3f692fe，工作區乾淨；本輪未 commit／push。完成四塔商品的單排商店（輔助設施保留但暫不販售）、hover／點擊展開的緊湊時間線、持有遺物圖示列，以及實際出生後的未讀通知／共用敵軍圖鑑。詳情向 LevelHUD 借用暫停並還原原狀態；通關 v1 保存加入 codex section，舊檔相容。沒有修改原生／導航、戰鬥／波次 Resource 或模型。

本輪 PASS：新整合 headless 78／rendered 81；商店 headless／rendered、cards、拖牌、traffic100、relic stacking／rewards／mechanisms113／rendered input、rendered level_flow／HUD／pause_menu／timeline templates、wave_spawn_groups、troop_resources、level_catalog、synergy rendered input67，failures皆0。初輪舊測試固定6張商品、3兵種、立即出生與舊空艇節點路徑已更新為目前契約；初輪解析／取樣問題已修正重跑。實際 Frontier UI 及800×600／1600×900截圖已檢視。日誌 .godot/ui-slice-*.log，截圖 .godot/test-results/ui_slice_a/。git diff --check 另於交付前核對。

預設user://／shader cache受環境寫入權限限制，部分既有整合測試留下保存警告；新增跨局／舊檔保存回歸使用隔離的可寫路徑且通過。未跑Web（仍缺路網WASM）、完整15波、效能或真人驗收。完整責任／入口／限制見 [UI Slice A](ui_slice_a.md)。下方為歷史階段紀錄。

## main 歷史紀錄（合併前；移除圖鑑及遺物詳情的決策由本次整合取代）

2026-11-07 進度頁：移除遊戲內敵軍情報按鈕／面板與「新 N」提示，主畫面與暫停選單新增「進度」，列出六塔、全部敵人與 21 件遺物的名稱、描述及數值／特性；遺物名稱下方以對應塔色小字標示使用情境，三選一卡片相同；開波提示的兵種圖示改為暫停並開到該敵人。新增 tests/menus/progress_page.gd（中英文無漏 key）。實際 main_menu、synergy/input、tutorial/intro、headless level_flow、road_flow_preview 通過；pause_menu 的 Restart fixture 失敗與 pause_navigation 的敵人準備錯誤在修改前提交版相同，未修。

2026-11-07 開場改為全白品牌畫面：Web shell 只顯示左 Godot（深色無框）右 team_icon；Boot 同畫面加細長進度條與小字；主選單就緒後 logo 淡出、白底再淡出。Logo 開場淡入 0.8 秒（Web 用 CSS、桌面用 Boot）。選圖進關卡維持白底，雲海載入版本已依使用者要求撤回。Web 實測 shell、Boot、轉場 logo 位置一致，無 console error。發現隱藏 IntroLogos 在 Web 尺寸為 0（Windows 不會發生），以 refresh() 修正並在 startup_loading 加回歸。實際 menus/startup_loading、main_menu（--resolution 1600x900）、level_selection 與 headless tutorial/intro 通過。menus/scene_loading 有 2 項失敗，修改前提交版相同（第一關為教學時 start_allowed 為 false）。main_menu、scene_loading 含滑鼠輸入，需獨佔視窗焦點，與瀏覽器同跑會假失敗。tests/menus/web_loading_shell.cjs 已更新但未執行（本機無 Playwright）。

2026-11-07 教學改用新版卡牌：starting_01～03、升級牌與新商品改引用基礎版配置（直線、L型、旁直線路、直路），全部走 imported_tower_visual；移除教學專用 bridge.tres（tile_presets/bridge.tres 仍供其他用途）。迫擊砲 2×2 在此地形只有 turns 0／2 合法，指定為 (5,0,1)、turns 2 坐進轉角，文案改為不寫死角度。Godot 4.7.2 headless 與實際 tutorial/intro、headless level_flow、level_catalog、cards、card_names、tower_integration 通過。放第三張牌的 0.5 秒停頓來自道路流量筆觸：教學在此之前隱藏，road_flow shader 首次繪製編譯 5 個 program；RoadFlow 改在載入時以相機下次像素常駐物件編譯。

2026-11-06 Shader 收斂：依使用者要求將 3D 純色材質收斂為 SolidMaterials 的不透明／半透明兩組旗標（28 個場景／資源檔、151 個材質），移除 hologram 深度預通道及之前加的常駐圓環。Web tutorial 進關卡前 program 121→77（scene StandardMaterial3D 約 60→16），主選單前 84→61。放第一座塔原本是下一步舊 model hologram 首次繪製深度預通道材質，凍結 4.4–5.2 秒，現為約 0.4–0.6 秒的首次編譯；波次中 0 link、最長單幀 35ms。視覺差異：舊 model hologram 改為原色不透明，爆散碎片與落地圓環改無光照。headless mechanisms（114）、tower_restoration、tower_integration、combat_bursts、card_drag_placement、cards、tutorial/intro、level_flow、balance/rules 及實際 combat_bursts、tutorial/intro、tower_restoration 通過。cards/card_preview 在修改前的提交版 headless 即逾時，未查原因。未驗 Frontier 全程及其他 GPU／瀏覽器；瀏覽器 shader 快取對冷啟動的影響未隔離。

2026-11-06 迫擊砲落地卡頓：Web 每發落地約凍結 1 秒。攔截 WebGL 呼叫確認每次落地重新連結 5 個 program，burst 結束又全部刪除；原因是 mortar_impact 複製出全專案唯一的發光＋半透明材質，釋放後 shader 隨之刪除。RestoredBursts 改由掛在相機下的次像素常駐圓環持有該變體，於載入遮罩下編譯。同次另發現第一次擊殺編譯 death_burst 的 10 個 program，造成約 4 秒凍結；BurstEmitter 改在載入時預放一個次像素特效。Web release（Frontier 同佈局前兩波、窗格顯示中）修正後 63 秒內 linkProgram／deleteProgram 皆 0，載入期 link 26→41，最長單幀 62ms；headless mechanisms（114）、tower_restoration、combat_bursts、level_flow 及實際 combat_bursts 通過。窗格隱藏時 rAF 會節流，當時約 1 秒的尖峰不可當效能數據。未驗證其他 GPU／瀏覽器或完整 15 波。

2026-11-06 合併 origin/main：依使用者「merge with main」指令，將 origin/main `f72420b` 合併至 feat/ui_suggestions（原 HEAD `af3e9e5`）。保留教學、鏡頭左右鍵、1x／2x／3x、遺物圖示列與開波對話框，並納入 Phase 5 五 ACT／生命／勝敗、Tower Tile Editor、道路凹槽與 Art Slice D–F。Frontier 要求 tutorial 前置；tutorial.tres 設定 reward_final_act，維持第 3 波遺物選完才記通關。本節以下的舊 HEAD 與「未提交」敘述均為當時快照。

本次合併驗證：重建 `road_graph.candidates.*` 的 Windows／Web debug 與 release，重新匯入翻譯。Godot 4.7.2 headless level_catalog、level_flow、tutorial/intro、balance/rules（67）、road_refinement/rules（744）、camera_orbit 及 Compatibility 實際 tutorial/intro、camera_orbit、menus/level_selection 通過；輸出在 `.godot/merge-main-2026-11-06/`。未跑完整回歸、Frontier 全 15 波、真人遊玩或合併後的 Web 匯出／瀏覽器。

2026-11-05 鏡頭左右鍵對調（HEAD `6a58b02` 後）：左鍵由卡牌以外起拖平移，右鍵可由地面、卡牌或其他 UI 起拖繞中心旋轉；保留 4px 點擊／拖曳分流、左鍵卡牌拖放、單擊右鍵旋轉卡牌及原旋轉速度／平滑、暫停與設定 navigation lock。平移捕捉後可跨卡牌，左鍵直接按在卡牌（含停用牌／商品／牌背）則保留原操作。教學中英文、README、驗收提示及操作共識同步更新，取代下方歷史記錄的右鍵平移／左鍵旋轉。

本次 headless camera_orbit、pause_navigation、tutorial/intro 通過；Godot 4.7.2 Compatibility 實際 camera_orbit、pause_navigation、pause_menu、card_drag_placement、tutorial/intro 全通過，涵蓋角速度／完整畫圓、左右鍵點擊分流、跨商店平移、卡牌上右鍵旋轉、卡牌拖放不動鏡頭、暫停血條投影／設定阻擋及完整三波教學。翻譯匯入與 `git diff --check` 通過。證據在 `.godot/left-pan-right-orbit-2026-11-05/`；未跑完整回歸、Web 瀏覽器或長局平衡。

2026-11-05 教學改為首關與三波：此版取代下方五步教學初版的「買牌即通關／獨立可選」設計。tutorial 為 1 ACT、3 波（4／6／8 名步兵，獎勵 20／10／10）；Frontier 直接要求 tutorial，Bridge 直接要求 tutorial 與 frontier，依既有 DAG 排為 tutorial → frontier → bridge，舊的後續關卡完成紀錄也不能略過教學。首波後維持五步商店／升級引導，買到新塔只解除教學規則並轉為自由實戰，繼續第 2、3 波；第 3 波與普通最後 ACT 遺物獎勵完成才保存通關及解鎖。

初始牌改為 intro.tres 的 Starting Cards 引用三個獨立 starting_01～03.tres，可改 Tower／Tile Preset 及順序；文案讀實際塔名、升級 hologram 搜尋同種塔，升級牌不再限定第一個卡位。修改入口與資料限制見 assets/data/tutorial/README.md。Godot 4.7.2 headless tutorial/intro、level_catalog 及 Compatibility 實際 intro、main_menu 全通過，涵蓋三波、購買後仍未通關、自由放新塔、ACT 獎勵、第一關預選／後續解鎖及舊紀錄守衛、修改初始牌順序與升級目標、重玩重置；`git diff --check` 通過。證據在 `.godot/tutorial-three-waves-2026-11-05/`；教學測試仍以工具清敵，未驗長局平衡、完整回歸或 Web 瀏覽器。

2026-11-05 五步教學：在 `feat/ui_suggestions`、HEAD `7c1dfcf` 上新增可由選圖頁選擇的「第一條防線」（tutorial.tres），共用 level.tscn，地形與起終點保存在獨立 GridMap 場景。固定哨塔／迫擊砲／弩砲跨橋牌，前兩張依 hologram 在橫／縱道路以 0／90° 放置形成繞道，第三張自由合法放置。開波後四名步兵；清波與砲彈結束接保證哨塔購買／原塔升級，之後才允許付費刷新並保證交叉火力。最後購買才保存 tutorial ID，不走該教學的 ACT 遺物／擴張；Frontier 不新增前置條件。可選 TutorialDefinition／Director 與放置、商店 policy 預設不作用於一般關卡，原始 Frontier、兵種與塔平衡 Resource 未修改。

本次 Godot 4.7.2 Compatibility 實際 tutorial/intro 以相機、卡牌、R 旋轉、地圖／開波／購買／刷新點擊完成五步，含拒絕錯誤操作、金幣、暫停隱藏、重新進入重置與中英文 1280×800／800×600 代表畫面，通過；headless intro、card_shop、level_flow、level_catalog 及實際 menus/level_selection、main_menu 通過，`git diff --check` 通過。兩個既有測試的舊假設同步修正：level_flow 允許已明訂的快捷鍵／兵種名／遺物 tooltip，level_selection 完成最後 ACT 後先選遺物才檢查通關解鎖。證據在 `.godot/tutorial-2026-11-05/`；教學測試以工具清敵，不代表長局戰鬥／平衡、完整測試集合或 Web 瀏覽器已驗收。

2026-11-05 鏡頭平移改為右鍵拖曳：相機在 GUI 前捕捉右鍵，移動達共用 4px 門檻才平移；未達門檻於放開後遞送原點擊，保留單擊右鍵旋轉卡牌及試驗場工具。中鍵不再平移，右鍵可由卡牌起拖、跨商店持續、放開停止，離窗／失焦／設定鎖定清除捕捉。更新手牌與放置的右鍵組合保護。Godot 4.7.2 headless camera_orbit、camera_limits、pause_navigation 通過；Compatibility 實際 camera_orbit、pause_navigation、pause_menu、card_drag_placement 通過，包含右鍵點擊／拖曳分流、中鍵不平移、商店不誤觸、取消手勢、暫停投影及設定阻擋。camera_orbit 原本只搜尋正式單行地圖上的可放塔格而失敗，改用既有獨立 road_flow_fixture 並排除被 UI 遮住的測試落點，未修改正式地圖。`git diff --check` 通過，證據在 `.godot/right-pan-2026-11-05/`；未跑 Web 或完整回歸。

2026-11-05 遺物 Debug 重抽：三選一卡列下方新增中英文「重新隨機抽選（Debug）」按鈕，只在 debug 版本顯示；release 守衛同時保護方法。重抽沿用原 options 規則與遺物 RNG，不改持有、金幣或階段；未進選擇、暫停、提交後均拒絕，空候選保留原畫面。Godot 4.7.2 headless rewards 驗證候選合法／唯一、通用槽、持有與金幣不變、暫停／選定／耗盡守衛通過；Compatibility 實際 relics/input 點擊重抽、暫停及選取均通過，`git diff --check` 通過。證據在 `.godot/relic-reroll-2026-11-05/`，未跑 release 匯出、Web 或完整回歸。

2026-11-05 遺物文案：沿用使用者已改寫前十件的簡短效果提示，從 protagonist 至 reroll_discount 重寫其餘 11 件中英文說明，修正 protagonist 英文未完成文字；保留前十件文案及所有名稱、ID、效果參數。重新匯入 CSV 與兩語 `.translation`，Godot headless 驗證 CSV 欄位／key 唯一及全部 21 件中英文說明與匯入結果一致，`git diff --check` 通過；證據在 `.godot/relic-copy-2026-11-05/`。本次僅文字更新，未重跑畫面／戰鬥回歸。

2026-11-05 遺物選擇版面：將原 260×330px 選項縮為 184×272px 卡牌、間距 20px，圖示區 64px、名稱 18px、說明 14px，整組含 24px 標題對完整畫面置中。原本 Modal 的 80px 頂部留白改為獨立 Blocker 的點擊留白；Backdrop 覆蓋全畫面並忽略滑鼠，頂部暫停仍可操作。Godot 4.7.2 Compatibility 實際渲染檢查全部 21 件遺物、中英文、800×600／1280×800，卡牌尺寸、文字邊界、遮罩上下像素一致全部通過；relics/input 實際點擊頂部暫停及選取遺物通過，`git diff --check` 通過。記錄及截圖在 `.godot/relic-choice-2026-11-05/`；未跑 Web 或完整回歸。

2026-11-05 遺物圖示對應：在 `feat/ui_suggestions`、HEAD `7c1dfcf` 上，將 17 件專屬遺物 Resource 的 icon 改為 `assets/sprites/relics/<id>.png`，4 件通用維持 SVG；保留專屬的 alpha mask／塔色與既有機制參數。Godot 4.7.2 headless 匯入完成，逐項實際載入確認 21 件圖示路徑及非空圖片（17 PNG／4 SVG）通過，`git diff --check` 通過；記錄在 `.godot/relic-mapping-2026-11-05/`。本次未重跑畫面或戰鬥回歸。

2026-11-03 快捷鍵更新：遊戲速度改為 1x／2x／3x，Tab 與頂部倍速按鈕循環切換；Esc 優先於卡牌／商店取消操作，切換暫停／繼續。按住不重複觸發；暫停中的 Tab 保留選單導覽，設定頁維持 Tab 焦點／Esc 返回。headless level_hud、pause_navigation 與實際渲染的 level_hud、pause_menu、card_drag_placement 全部通過，涵蓋快捷鍵循環、重複按鍵、暫停鎖定、設定頁與拖牌時 Esc。記錄在 `.godot/shortcuts-2026-11-03/`；未跑 Web 瀏覽器或完整測試集合。

2026-11-03 持有遺物介面：移除左側本局遺物按鈕／收藏面板，改為獨立於手牌的固定螢幕橫列，28px 圖示由左至右依取得順序新增，hover 提供名稱及說明；Screen Margin 預設左距 16px、底距 216px，不跟隨卡牌移動／收合／動畫，暫停與三選一時隱藏。原先跟隨手牌向上堆疊的版本已依使用者修正取代。最終版本的實際 relics/input 驗證取得份數、左右順序、固定留白、移動手牌根節點及收牌後位置不變，通過；前一版另通過 rewards 與 synergy/input（67 項）。Godot 4.7.2 Compatibility、RTX 3050 Laptop；最終版證據在 `.godot/relic-row-2026-11-03/`，前一版在 `.godot/relic-icons-2026-11-03/`，未跑 Web 瀏覽器或完整測試集合。

2026-10-30 狀態顯示修正：相機平移／縮放後，MultiMesh buffer 的新位置沒有刷新 canvas 繪製命令快取的裁切範圍，狀態最初落在畫面外預留區時會持續漏畫。enemy_status_batch 的非空提交改為同步 queue_redraw，保持共用批次。新增四個畫面邊緣移回中央的實際像素回歸，修正前四案皆缺少全部狀態、修正後全數通過；既有 2,048,000 像素對照、圖集／容量／重用／樣式烘焙與 pause_navigation 暫停鏡頭回歸通過。Godot 4.7.2 Compatibility、RTX 3050 Laptop；本次證據位於 `.godot/status-2026-10-30/`，未執行 Web 瀏覽器或完整測試集合。

2026-10-29 UI 更新：每個入口在準備期常駐顯示置中開波文字與橫排兵種圖示，hover 單個圖示拓寬邊框並顯示該入口數量；標題開整波、圖示開敵軍情報，沿用流量篩選、配額與階段鎖定。塔名／等級提示改為 24px 白字黑框的螢幕 Label，不隨鏡頭縮放。Godot 4.7.2 Compatibility 實際渲染的 road_flow_preview、level_hud 與 synergy/input（67 項）通過；另通過 headless 流量回歸及中英文各 0／1／9 兵種版面檢查。12 兵種橫向捲動、入口分配、hover 不重建排程、開波／ACT／重開與暫停恢復均由流量回歸覆蓋。本次記錄在 `.godot/wave-icons-2026-10-29/`，未執行 Web 瀏覽器驗收或完整測試集合。

核對日期：2026-10-23（Asia/Taipei）。本文件是新工作階段的起點；玩法共識看 [AGENTS](../AGENTS.md)，細節看 [systems](systems.md)、[Phase 3](phase3.md)、[Phase 4](phase4.md)。測試結果只對下述版本及環境成立。

## 最新 Git 更新授權：2026-11-05

使用者在 Art Slice F 完成後要求「git更新 並 push到遠端」，本次提交累積的 Modeling Skill、Blender 建模來源／腳本／預覽、Godot 資產、Art Slice E 正式接入及 F 配色與測試文件。成果提交為0776f4b。開始核對 HEAD 為9b9a7f9，首次fetch時同步；推送前遠端新增兩筆提交至df4e224，因分岔被拒。使用者以「好」明確授權合併遠端後正常push；本次merge無衝突，遠端與原基準無檔案差異，合併後僅補記授權文件。目標仍為 origin/experiment/routing-sandbox。可重建 ZIP 及 Blender 自動備份加入忽略，保留本機檔案；未操作 main worktree、rebase／reset／clean 或強制推送。以下各階段「未commit／push」為當時快照。本次 Git 更新沿用剛完成的 F 測試，未重跑遊戲測試；提交前執行 staged diff --check。

## 最新配色：Art Slice F，2026-11-05

六塔保留暖灰白主體，在功能區加入低彩度塔種識別色。正式／預覽預設B；assets/data/rendering/tower_color_identity.tres的Variant可切A回到原色，F6 tests/combat/tower_color_identity.tscn以A/B及1/2/3切換六塔、192塔與最遠距離。管線只替換31個共享Mesh的COLOR，不改幾何／動畫／材質／玩法；GLB與A基準保留。完整交付與重建方式見 [Art Slice F](art_slice_f.md)。

本輪PASS：Godot4.7.2匯入、A與B各84配置／旋轉及實際事件動畫、既有tower_restoration／card_drag_placement、三組Compatibility GPU A/B截圖（塔外背景與UI差異0）、非COLOR資料／法線完全一致、深色機械不變、重建31個B hash不變／50個A與GLB基準檔不變。初輪headless Dummy音效退出殘留已定位，測試關閉該音效並清理場景；正式音效未改。未做本輪Web、完整十五波、真人辨識或新效能測試。保留前輪未提交工作，沒有commit／push。

## 最新接入：Art Slice E，2026-11-05

六塔已接入正式TowerDefinition.visual_model與TowerBodyVisual；來源GLB不重製，舊model保留fallback／音效。新wrapper／GLB純色衍生批次在assets/models/towers/integrated/，共31個網格實例，動畫與砲口獨立；新增imported_tower_visual負責事件、方向、間隔調速與閒置停止。正式／預覽共用外觀factory，預覽保留配色與格面紅綠提示。完整說明見 [Art Slice E](art_slice_e.md)。

本次PASS：84組配置／旋轉實際放置與預覽比對；CombatSystem射擊事件、兵營首次部署／重生、四向／雙舷獨立與同時播放、快速重觸發／缺失動畫；tower_restoration、towers、tower_obstacles(464路線)、cards、card_drag_placement、mechanisms(113項)、stacking、traffic/integration(104項)、construction/placement(34項)。正式Frontier六塔GPU截圖與192活動視覺短測完成（RTX4060 Laptop，平均5.46ms／幀，非通用效能保證）。

Web實際匯出失敗：缺少既有bin/road_graph.candidates.web.template_release.wasm32.nothreads.wasm，未執行瀏覽器測試；project.godot／export_presets已還原。未做真人操作、完整十五波或長時間測試。Lv2/3保留數值與標籤，使用本輪Lv1造型，沒有新增升級零件。沒有commit／push。

## 最新視覺資產：Art Slice D，2026-11-05

完成 [六塔統一配色與功能動畫](../tools/assets/blender/art_slice_d/model-spec.md)：沿用既有模型，兵營只新增雙門；六塔共10個獨立一次性動畫，來源、Python、GLB、APNG與關鍵影格保存在工具側。新遊戲資產準備在 `assets/models/towers/art_slice_d/`，包含GLB／.import、僅限本批的EditorScenePostImport、共用solid_color烘焙網格及獨立`*_visual.tscn`，尚未被TowerDefinition使用，沒有改寫戰鬥或放置。

11-04 Godot4.7.2原始GLB與烘焙後場景均通過10片段播放、末幀復位、尺寸／朝向／砲口／獨立方向與Airship移動層級檢查；Compatibility GPU產生實際近景／18.5尺度圖。11-05續做兩次建置數量與規格一致、原六塔來源SHA不變，雙門73幀與入口／彼此無表面交叉。APNG為12fps真實渲染取樣。未做正式TowerBodyVisual掛載、事件時序、Lv2/3、hologram、Web或效能驗收；巨弓約3秒片段不能直接改寫既有1.4秒攻擊間隔。完整NodePath與待接入清單見成果文件。

## 最新美術建模：五塔家族，2026-11-04

完成 [tower_family](../tools/assets/blender/tower_family/model-spec.md)：哨塔、兵營、迫擊砲、十字火力、飛行艇，各自獨立 .blend／Python入口／GLB／兩視角與遊戲尺度圖；另有既有巨弓C＋五塔四向比較與最遠縮放。風格沿用暖灰白＋功能深色，量體依1×1／2×2／1×2區分。無攻擊動畫，無Godot接入或遊戲系統修改。

本次驗證：五塔footprint越界0、非流形邊0、退化／同mesh重複三角形0；GLB無動畫／貼圖／外部依賴，重新匯入AABB最大誤差小於1.2e-7。重跑後幾何與 owned 數量相同，巨弓來源hash不變。Blender 5.2.3寫含集合實例的scene library曾崩潰（MCP WinError10054），改隔離背景程序保存正常工作檔並完成渲染。迫擊砲不同preset角落錨點須後續依規格平移外觀，未做自動掛載；未跑Godot／Web／效能驗證。可編輯網格尚未做正式靜態合批。

## 最新美術驗證：Great Ballista C 上色與攻擊，2026-11-04

使用者指定以C / Detailed繼續第二輪，仍僅Blender視覺驗證。成果位於 [great_ballista_round2](../tools/assets/blender/great_ballista_round2/model-spec.md)：保留46 mesh／1352三角形與L形占格，暖灰白＋少量功能深色，增加純pivot／物件關鍵影格的3秒攻擊循環。交付兩個靜態視角、白模配色對照、近景與1280×800／18.5實際尺度APNG、六格姿態及可重跑腳本／.blend。

Current PASS：MCP建置／姿態檢視、重跑數量一致且原物件變換與第一輪來源保留、72幀非飛行構件footprint越界0／非流形0／非正行列式0／首尾矩陣差0、PNG真渲染、兩份APNG各36幀的CRC／時序／patch邊界及六取樣幀無損重建。箭補回為預覽用的可見性切換，無上膛人物／音效／新特效。未修改戰鬥、正式資料或地形；未建立本輪GLB、未跑Godot／Web／效能／正式整合。詳細限制與重跑命令見成果文件。

## 最新美術探索：Great Ballista A/B/C，2026-11-04

使用者授權第一輪 Blender Art Slice，明確不接入 Godot／不改遊戲邏輯／不做攻擊動畫。來源、三版獨立 .blend／GLB、統一正交預覽及完整比較說明位於 [great_ballista_slice](../tools/assets/blender/great_ballista_slice/model-spec.md)。沿用右後裝填格的 L 形 `(0,0),(0,1),(1,1)`，錨點0、Godot −Z正面；兩格主武器＋一格箭架，暖灰白主色。A/B/C為276／548／1352三角形，共同比例、材質及鏡頭。

Current PASS：MCP程序建模與camera檢視、三版獨立圖／並排圖／四方位比較／初始與最遠遊戲距離PNG、重跑數量一致、逐mesh非流形／footprint越界／負行列式均0、GLB僅目標節點與兩材質且無貼圖／相機／動畫、四份 .blend 重新開啟及主檔渲染。保留原 Blender Cube／Camera／Light；輸出檔不帶入。父目錄 tools/assets/blender/.gdignore 隔離原始檔與Art Slice GLB。未修改任何正式遊戲邏輯、資料或資產；未跑Godot／Web／效能／正式接入驗收。視覺建議以B作後續基準，C近景改善在遊戲遠景收益有限，待使用者比較。

## 最新文件工作：3D Modeling Skill，2026-11-03

起始核對分支 `experiment/routing-sandbox`、HEAD `9b9a7f9`、工作樹乾淨。新增 [.agents/skills/bwar-modeling](../.agents/skills/bwar-modeling/SKILL.md)，包含美術原則／檢查清單、專案場景契約及 Blender MCP→GLB→Godot 流程；同步 AGENTS 與架構索引。來源文件規定 `.blend`／Python 留在工具側，GLB 入 assets；標明多格 TowerBodyVisual 不會因只換 TowerDefinition.model 而全面套用，以及共用 shader 所需自訂通道。

本次僅文件與 Skill；未修改 Blender 場景、未製作模型、未修改遊戲邏輯／資料或既有資產，未執行遊戲／Web 測試與 GLB 接入驗收。Current PASS：基本 frontmatter／命名／必要欄位／未完成標記檢查、三份 Skill 文件相對連結與三處入口連結、git diff --check。內建 quick_validate.py 因本機 Python 缺少 PyYAML 無法完成；以不安裝套件的基本結構檢查補充，未宣稱完整 YAML 驗證。下方遊戲 PASS 均為先前工作結果。

## 本次 Git 更新授權：2026-11-03

使用者於道路、橋頭、寬路流線及雙向路肩接觸暗部完成後再次要求「git更新並push到遠端」，授權提交目前全部相依修改並正常推送 origin/experiment/routing-sandbox。已 fetch 核對遠端；保留本輪實作與驗證，提交前核對 diff --check。下方各階段「未提交／不 push」是此次授權前的歷史狀態，不再限制本次提交與推送。未操作 main worktree，未執行 merge／rebase／reset／clean 或強制推送。

最新路肩補強：路面內側加入0.06格寬、0.46強度的漸淡接觸暗部，受光側也能讀出凹槽。雙向固定光源渲染163項通過，兩側根部亮度約為鄰近路面的0.76；補強後 depth_flow 真渲染5128項亦重跑通過。原始結果在 `.godot/test-results/bank_contact/`／`road_depth_flow/`，忽略的測試產物不納入提交。

## 最新工作：道路凹槽、橋頭與寬路流線，2026-11-03

起始仍為 `experiment/routing-sandbox`／HEAD `4b0d2fe`，沿用上一輪全部未提交成果；本輪不 commit／merge／rebase／reset／clean／push，不操作 main worktree。僅新增道路高度／接合及流量視覺修改；塔模型、戰鬥、商店、敵軍與原生選路未再更動。

RoadSurface 同一網格以路面0／路肩0.065／斜面寬0.045形成凹槽，塔／石地基礎仍為0。木橋不再當作完整實心相鄰地面；開放橋保留橋台與同網格接合面，側邊已有地面則用連續石路；索引及向上面向亦經覆蓋驗證。新增 WideRoadFlow 以全雙向道路臂／共用交會區投影完整配額行程，窄轉寬共用真實入口，反向時鐘各自保存，內部換道保留原時間為停留；建造預覽多傳候選快照，未改排程或RNG。

Current PASS：新 depth_flow rendered5128／headless5111（4650覆蓋、17像素、120名真正三兵種配額，五組0備援）；原流量連續性含78像素／56線寬、流量預覽含Hover／配額／RNG；放置744、Construction placement34／regression54／rendered input32、裁切input13、編輯器rendered input48、地塊動畫／變種；PortalGraph／native_candidates286／route_batch／多入口／dead_end_edits／traffic104／synergy routing357；Frontier180幀渲染啟動。C++本輪未改，未再build。下方1722／458等是前輪結果，沒有在本輪重跑。

人工 F6 `tests/road_refinement/depth_flow.tscn`，1–9／0選案例、R改格子旋轉、Space短筆觸動畫；26張截圖與JSON在 `.godot/test-results/road_depth_flow/`，logs `.godot/road-depth-*.log`。細節、根因、檔案及當次證據見 [道路修正](road_visual_and_placement_refinement.md)。所驗配置未見缺面／格線／額外支線，極端不規則交會仍有安全保留原位置的備援；Web／release遊玩／效能／15波／真人未測，等待人工驗收。

## 前輪工作：道路視覺與建造裁切，2026-11-03

起始核對 `experiment/routing-sandbox`／HEAD `4b0d2fed64731ad5bb5c9452d66a0f4b10022441`，工作區乾淨。本輪依新任務不 commit／merge／rebase／reset／clean／push、不改 main worktree；下方 Git 授權是上一輪已完成的操作。

已完成道路遇既有塔全 footprint 裁切、預覽／提交同源、雙向接口寬路聯集、塔旁終止邊界、移除塔下重複基板，以及原生 block-cut 完整合法路線灰化。沒有改20＋1資源、戰鬥數值、經濟／商店／遺物或波次。主要檔案、設計與限制見 [road_visual_and_placement_refinement](road_visual_and_placement_refinement.md)。

Current PASS：新增規則744、rendered裁切input13；20＋1 rules1722／combat104／rendered input118；編輯器rules458／rendered input48／組合29；Construction placement34／regression54／geometry51／rendered input32；cards／tile_presets／rendered拖牌；combat／tower_restoration／stacking；traffic104、synergy routing357、RoadPortalGraph／native_candidates286／route_batch／多入口／dead_end_edits／road_flow_preview；tile_animation／tile_variants。Windows native debug／release重建，C++ edit_guard3584編輯oracle通過。Frontier正式level180幀渲染啟動通過。原始資料在 `.godot/road-refinement-*.log` 及 `.godot/test-results/`，初輪失敗／短timeout保留，最終結果見詳細文件。

人工入口：F6 `tests/road_refinement/gallery.tscn`，A全覽、1–9／0聚焦；實際放牌用原 `tests/tower_tile_editor/playground.tscn`，文件附原基礎版迫擊砲L型＋哨塔直線的重現座標。新增14張真實道路／點牌／拖牌／提交截圖在 `.godot/test-results/road_refinement/`；六塔12張等級圖亦已重產。已由agent檢視，未宣稱人類美術驗收。

NOT RUN：Web native／匯出／瀏覽器、Windows release遊玩、效能、Frontier全15波及真人。舊wasm無route_cells時保留中性色並警告，Web上線前需重建；沒有修改Windows防護。選圖頁無腳本預覽與手工主選單橋景仍使用原素材。完成後等待人工驗收。

## Git 更新授權：2026-11-03

使用者在塔體／射程／預覽工作完成後要求「git更新並push到遠端」，授權將目前相依的施工原型、Tower Tile Editor、使用者保存的地塊／Frontier 配置及20＋1更新一併提交，推送至 origin/experiment/routing-sandbox。已 fetch 核對遠端，更新前本地領先14個提交、落後0個；不改 main worktree，不做 merge／rebase／reset／clean 或強制推送。下方「未提交／不 push」敘述是本次授權前的歷史快照。程式未再修改，沿用本輪已完成的驗證，提交前另核對 git diff --check；測試原始輸出仍留在忽略的 .godot/。

## 最新工作：20＋1 塔體／射程／預覽，2026-11-03

核對 `experiment/routing-sandbox`／HEAD `e87f8288cb97b85d71c4b38dcb7dc7a67754bb63`，在既有未提交成果上繼續；沒有 commit／merge／rebase／reset／clean／push，未操作 main worktree。下方整合與 stash 紀錄是先前工作，本節才是本輪測試。

已把保存的「基礎版」二十份配置與既有兵營接入正式抽牌，組合標記 variant_group=base；資源／名稱／權重仍同源。新增 footprint 幾何與低面數完整組件模型，Lv1–3 外觀及哨塔 Lv3 視覺封頂；迫擊砲／交叉火力的整體中心、弩砲主軸、側舷雙側各2×3與巡航／右舷同步。放置預覽區分塔體、道路與連續範圍，不畫道路接口與射程內部格線。傷害／攻速／價格／成長保持原數值。主要入口與完整映射見 [tower_visuals_and_preview](tower_visuals_and_preview.md)。

本輪 Current PASS：新 tower_visuals/rules 1722、combat 104、真渲染 input 118（全部21份 selector／補牌／旋轉／放置、六塔疊級、開波）；原 tower_tile_editor rules 458、rendered input 48（兩波）、combinations_input 29、card_drag_placement；headless cards／tile_presets、combat／tower_restoration、relics stacking／mechanisms 113／rewards、construction geometry 51／regression 54、traffic integration 104、balance rules 67。Frontier 正式 level 180幀渲染啟動通過；Gallery 六塔12張等級／範圍圖與六塔實際預覽已產生並檢視。數字為各 suite 自己的斷言數，不混稱遊玩場次。

輸出在 `.godot/test-results/tower_visuals/` 及 `.godot/tower-visual-*.log`。初輪的舊單格／方塊／候選身份斷言與新兵營輸入 fixture 的單通道不足均已修正重跑；失敗 log 保留，不算最終 PASS。最後 editor import 無腳本／資源解析錯誤，但有 Godot 使用者設定路徑無寫入權限；rendered 另有 user:// shader cache 目錄警告。未解除或修改 Windows 防護，未宣稱完整 Editor 互動驗收。

人工入口：`tests/tower_tile_editor/playground.tscn` 選「基礎版」；`tests/tower_visuals/gallery.tscn` 用1–6／R／A看塔種、四向與射程。兵營需先有可繞行道路。造型採共用程式組件／快取，極端自訂 footprint 仍需美術驗收；兵營原模型保留。未跑 Web、release、效能、真人或Frontier全十五波，未改／重建 C++。本輪完成後停止，等待人工驗收。

## 先前整合：2026-11-03

本次由 experiment/routing-sandbox `4440da4` 合併 origin/main `d36a866`，保留五 ACT／十五波、生命、勝敗、經濟與 Boss，整合 Boot／選單、選圖／解鎖、通關 ID、逐 ACT 擴張、預熱與原生候選優化。勝利才記通關，重新開始保留所選 Level。下列量測均為歷史證據；本次驗證與 stash 恢復結果另見 `.godot/merge-2026-11-03/`。使用者授權本次 Merge Commit；stash 恢復的本地修改保持未提交、原 stash 保留，不 push。

本次合併樹驗證：Godot 4.7.2 headless editor import 無腳本／資源錯誤；Windows debug／release 原生擴充建置通過。headless 通過 balance/rules（含勝利保存與敗北不保存）、level_catalog、level_flow、act_spawn_expansion、terrain_endpoints、relics/rewards、traffic/integration、synergy/routing、native_candidates、route_batch。rendered 通過 level_selection（含結果畫面重開）、startup_loading、scene_loading 及 main_menu；main_menu 需以 --resolution 1600x900 啟動以涵蓋最大測試 viewport，預設較小視窗的初輪滑鼠輸入失敗仍保留。scene_loading 的 Invalid data／Unavailable 為預期失敗恢復案例。未執行 Web 建置／瀏覽器、完整長局或效能重測；stash 恢復後的驗證另記，不混同本次 Merge Commit 的成果。

## stash 恢復與本次驗證：2026-11-03

Merge Commit 為 `e87f8288cb97b85d71c4b38dcb7dc7a67754bb63`（父提交 `4440da4`、`d36a866`）。其後使用 `git stash apply` 恢復 `60a92248d2e091dfede9ffefdaf3ee6e6ba28826`，保留原 stash；恢復的 tracked／untracked 修改均不另行提交。Frontier 保留 stash 的編成與資源改動（目前首波僅 Quickfeet），並遷移至 ID／逐 ACT 擴張設定。施工開波先原子確認草稿，保留載入鎖定與失敗恢復商店。獨立施工／塔牌編輯器的舊座標欄位已遷移為同位置的地形端點，不更改路網或波次。

恢復後 Current PASS：headless editor import；cards、tile_presets；construction shapes／placement／regression／geometry；tower_tile_editor rules（458）；balance/rules；level_flow；traffic/integration；rendered construction input（32）、tower_tile_editor input（48）與 combinations_input（29）。翻譯 142 列的兩種語言逐項與 CSV 相符；Frontier 15 波、穩定 ID、關閉入口擴張及自建 catalog 的資源引用驗證通過。日誌／JSON 位於 `.godot/merge-2026-11-03/`。套用前額外產生的 tower_tiles 備份位於該目錄的 `pre-stash-tower-tiles/`；其兩份新增配置亦保留於原目錄，沒有刪除使用者資源。Web、真人、效能與完整十五波實戰未重測。

## 已恢復的本地工作（以下為歷史驗證）

## 最新修改：測試組合與高塔身，2026-10-26

在現有未提交成果與使用者已編輯的 Frontier／塔資源／自建配置上增加：內建排除／清單隱藏、可命名的跨塔種配置組合、套用／切換後重開獨立測試，以及一格高的額外塔身與一致預覽。組合約束實際商店、補牌與 TowerMap 放置／升級，空池不回退；資料保存在既有 catalog 原生資源，舊索引可直接讀取。未改寫使用者資料、未 commit／merge／push，未改 C++ 或 Windows 安全設定。

本次新 `combinations_input.tscn` 真渲染 29 項 PASS，原編輯器 input 48／rules 458、Construction regression 54、cards／tile_presets 重跑 PASS。GPU 畫面已檢視，修正初輪對話框自動換行導致過高的版面；最終操作按鈕都在畫面內。保留已知 shader cache 權限訊息，無最終腳本錯誤。詳細使用與測試檔見 [tower_tile_editor.md](tower_tile_editor.md)。真人、Web、release 與完整長局未重測。下節為初版歷史驗證，不當作本次全數重跑。

## 初版工作：Tower Tile Editor，2026-10-25

核對分支 `experiment/routing-sandbox`、HEAD `4440da42402df2343d586265c55a3050e08c7c2d`。在上次 Construction Prototype 的全部未提交成果上繼續，未 commit／merge／push／reset／clean，未改正式／舊 worktree、六塔數值或 C++ DLL。

已交付獨立 `tests/tower_tile_editor/editor.tscn`／`playground.tscn`：可自由畫每份配置自己的連通多格塔體、道路、手動接口、原點／錨點與方向；具存取、複製、改名、權重、預設、安全封存及立即補牌。共用 TowerMap 真正阻擋全體格子，仍只建立一座塔，任何占格可升級；自訂兵營駐點經完整路網檢查。既有牌與塔保存幾何快照。獨立測試維持單卡立即提交、60 Gold／免費補牌／無敗北，沿用正式商店及混兵戰鬥；不安裝批次或幾何加成。

新責任位於 `scripts/tower_tile_editor/`，原生使用者資源首次儲存才建立於 `assets/data/tower_tiles/user/`。詳細欄位、存取／封存、A–E 人工情境及操作見 [tower_tile_editor.md](tower_tile_editor.md)。Preview 的隔離排程只在候選改變時計算，不寫歷史或消耗 RNG。編輯模式凍結世界並停用關卡輸入，修正鏡頭攔截畫筆拖曳。

本次規則 **458 項 PASS**，實際 Compatibility／RTX 4060 Laptop 渲染與滑鼠鍵盤 **48 項 PASS**，包含連續兩波、重開、原點／錨點、手動接口、取消捨棄、真實拖放及十字五格單塔。相關舊牌／建造／疊塔／交通／硬性選路／Phase 5 規則、波次／卸載、combat、真渲染拖牌／暫停回歸亦通過；Frontier 完成 120 幀渲染啟動 smoke，不代表全長局。原始輸出在 `.godot/test-results/tower_tile_editor/`，詳見工具文件。初輪實際輸入暴露的畫筆／鏡頭衝突已修正並重跑；初輪測試腳本的下拉索引、排程等待及 CombatSystem 取址錯誤已修正，不將帶 SCRIPT ERROR 的執行列為 PASS。

Godot Editor 的 SAC `~road_graph…dll` 封鎖未修改也未宣稱解除；這次使用直接 runtime 入口，可依工具文件的 PowerShell 命令啟動。渲染另記錄 `user://` shader cache 目錄權限訊息，但畫面、截圖與測試完成。未進行真人、Web、release、效能或正式十五波驗收；目前等待人工接受。下節是上一個 Construction Prototype 的歷史交接。

## 前次工作：Construction Prototype，2026-10-25

本次實際分支 `experiment/routing-sandbox`、HEAD `4440da42402df2343d586265c55a3050e08c7c2d`（Phase 5 已提交）。Oct 24 開始乾淨，Oct 25 從用量中斷留下的修改續作；新增建造原型全部保留未提交，沒有 commit／merge／push／reset／clean。正式／舊 worktree 未修改。以下 Oct 24 merge 補註是歷史，不能用其 HEAD 或未提交數量判定目前狀態。

已完成五複合形狀、明確接口及塔偏移、批次預擺／移動／旋轉／排序／撤銷／原子確認、唯讀下一波預測、兩種可撤回幾何獎勵及 A／B／C 可玩 Playground。開 [tests/construction/playground.tscn](../tests/construction/playground.tscn) 按 F6；F5 仍為 Frontier。正式塔／兵種／Frontier 資源未修改，C++ 未改也未重建。

當次證據和限制以 [construction_prototype.md](construction_prototype.md) 為準，原始 JSON／log／GPU 截圖在 `.godot/test-results/construction/`。五形狀、放置、批次／排程、幾何、真輸入與九組對照通過；相關舊牌、疊塔、交通、硬性選路、Phase 5 規則、波次、拖牌、暫停、流量預覽與 Frontier 啟動回歸亦通過。先前 Phase 5 全長局／Web／效能的歷史數字不算本次執行。Editor import 有環境權限／系統封鎖訊息，翻譯已匯入並由遊戲畫面驗證，未宣稱 Editor 互動驗收。

目前停在人工接受前；真人、Web、release、效能與正式十五波未重測。四 U 明顯擴張路網但仍讓同塔覆蓋多分支；兩 L 反向逐次放置亦能成功，不能把批次描述成唯一可達終局。下一步由使用者玩兩波比較操作負擔與輪廓，再決定是否進入正式規則；不要自行整合 main。

使用者後續回報 Editor 的 `~road_graph...dll`／`0xc0e90002` 對話框。已確認為 Application Control policy block（4551），本機 SAC 啟用、DLL 未簽章；直接 runtime 重跑 54 項 construction regression 通過，但 Editor 問題尚未解除。診斷及直接執行入口見 [native/README](../native/README.md#windows-編輯器載入封鎖2026-10-25)。未關閉防護、未重建／替換 DLL，不能宣稱 F6 已驗收。

## 歷史同步補註：2026-10-24

已完成 `origin/main`（`a5422c8`）→ `experiment/routing-sandbox` 的本地正常 merge，新 HEAD 為 `3fbad09d78085c9d646174cc9f4177fa46eba333`；原 Sandbox HEAD 為 `c33d425`，共同祖先為 `2fe5adc`。未 push，未移動本地 main 或修改正式 worktree。完整差異、衝突、修復與本次證據見 [Git 整合報告](../reports/git_integration_2026-10-24.md)。

### main 的歷史同步紀錄（2026-10-26）

2026-10-26 整合註記：本次依使用者指令，從 main `eb618c6` 合併 experiment/optimize_graph `cd6da3b`，工作目錄為 `D:\Windows\Desktop\begins-with-a-road`。以下分支、路徑、F5 入口及測試為 2026-10-23 歷史快照，不代表目前狀態。正式入口已改為 Boot → 主選單 → 選圖／本局設定 → Level；保留 Phase 2–4、C++ 候選／批次配額、GPU 模型與設定／解鎖流程。新增整合回歸核對交通倍率與硬性選路的批次／單筆一致性、群體狀態獨立及飛行高度；本次測試記錄位於 `.godot/merge-checks-2026-10-26/`，不沿用以下歷史結果。

本次整合驗證（2026-10-26）：Godot 4.7.2、Compatibility、RTX 3050 Laptop；29 項 runtime 回歸＋1 項真實波次編輯器檢查通過，涵蓋路線／批次配額／去環、九兵種、交通、六塔、遺物、ACT／卸載、選單／設定及實際載入預熱。Windows 與單執行緒 Web 的 debug／release 擴充建置成功；未跑現版 Web 瀏覽器、完整長局與效能對照。scene_loading 以故意失敗的目標驗證恢復流程，預期產生 Invalid data／Unavailable 診斷，無非預期引擎或腳本錯誤。詳細結果見上述目錄的 summary.json 及各項 log。

2026-10-26 UI 分支整合：依使用者指令，將 main `d36a866` 合併至 feat/ui_suggestions（原 HEAD `8155007`）。保留該分支的塔圖示、時間線場景、28px／零列間距與面板標題定位；情報清單的 anchors／offsets 集中在宿主場景，避免繼承重複。被刪除但仍受既有測試場景引用的 road_flow_preview 腳本及原 UID 採 main 版本，保留空 hover 回歸。先前 reset 留下的 129 份未追蹤檔案均與 main 完全相同，已備份至忽略的 `.godot/merge-ui-2026-10-26/untracked-backup/`。

UI 分支本次驗證：8 種中英文版面、批次路線、關卡流程、實際道路預測、67 項敵軍情報輸入、HUD 與主選單檢查通過。ui_scene_templates 有兩個時間線圓點像素斷言失敗；在獨立 main `d36a866` 副本重現相同兩項失敗，確認為既有問題，本次不改動時間線邏輯。原始 log 與 main 對照保存在 `.godot/merge-ui-2026-10-26/`。前述 29＋1 全通過記錄屬 main 合併時選定的測試集合，不代表本次這個額外像素測試通過。

Phase 5 原有 42 個 tracked 修改與 77 個 untracked 檔案已還原並保留未提交；安全 stash `d884400fc38ba15e429a5f1f9f2b260eb04948aa` 與 `.godot/merge-main-2026-10-24/original-files/` 仍保留。WIP 已在工作區，不要再次直接套用 stash。合併後 32 個代表性功能場景最終通過，另有正式入口 smoke、完整十五波渲染局／四次遺物／Boss／重開、獨立帳本及待提交樹的獨立驗證。Native runtime 已執行，Native build／Web／release／效能／真人未執行；初輪失敗與限制見整合報告。

以下是同步前的 Phase 5 實作交接與歷史量測；其中 `c33d425`、未進行 merge、29 項驗證等只描述該階段，不代表本次最新 Git 狀態或測試集合。

核對日期：2026-10-24（Asia/Taipei）。本文件描述本次實作與量測，後續仍須先核對實際 Git 狀態。完整 A–G 報告見 [Phase 5 最終證據](balance/phase5_final.md)，操作見 [README](../README.md)，共識見 [AGENTS](../AGENTS.md)。

## 1. 目前版本與範圍

| 項目 | 核對結果 |
|---|---|
| 工作目錄 | `D:\games\begins-with-a-road-routing` |
| 分支／HEAD | `experiment/routing-sandbox`；實驗起點 `c33d425`，本次 Phase 5 提交前 HEAD `3fbad09` |
| 開始狀態 | 乾淨；實際 HEAD 已不是需求中的舊快照 `2e2de2a` |
| 正式／舊專案 | `D:\games\begins-with-a-road`／`D:\games\card-tower-defense`，唯讀，未修改 |
| Git 操作 | 使用者後續「GIT更新」授權將 Phase 5 成果提交本機；本次未 push、reset、clean 或丟棄既有成果 |
| 引擎／原生 | Godot 4.7.2、Compatibility；沿用 phase4 Windows debug GDExtension，未改 C++／未重建 |
| SDK | `native/godot-cpp`：`e83fd0904c13356ed1d4c3d09f8bb9132bdc6b77` |

上一版交接屬於 Phase 1–4 文件整理；其「三 ACT／只有盾衛試配／勝敗未完成／本次只改文件」已被本次功能工作取代。舊版本可在 `c33d425` 的 `docs/HANDOFF.md` 查閱，不把歷史測試當成這次已重跑。

## 2. 正式玩法

F5 → `scenes/level.tscn` → `assets/data/levels/frontier.tres`，五 ACT／十五波、九種既有普通兵與一隻最終攻城巨獸。不限時準備、手動開波、原 1.5 秒開場。第 3／6／9／12 波後各三選一，不發第五件遺物，不自動加入口。

防線生命 20，普通漏敵扣 1、巨獸漏敵敗北。敗北清除待出生／存活敵人且不發該波獎勵；勝利須等敵人及在途攻擊結束。兩種結果均鎖建造／交易／開波，結果按鈕重載場景恢復 1x、未暫停與全新狀態。沒有存檔、局外成長或新貨幣。

初始三張免費塔牌、9 Gold、開場商店。擊殺收入仍為 0，波次獎勵依序 9/9/9、11/11/11、12/12/12、14/14/14、15/15/0，共 168。塔價 sentry/ballista/broadside/crossfire/mortar/barracks=9/8/8/10/9/8；傷害 12/30/16/8/24，兵營友軍6。間隔、幾何、成長、Lv.3 上限及原有 17 專屬遺物不變。

巨獸適配舊裝甲撞槌模型與雙塔癱瘓，1200 HP、速度倍率 .4、8 秒冷卻＋1.2 秒前搖、3 格內最多兩塔癱瘓 3 秒。模型在本專案內自足；不帶入舊管理器、動態插怪或威脅選路。沿固定行程，保留減速／冰霜／擊退／兵營攔截，狩獵不處決 boss。

## 3. 系統與關鍵入口

| 責任 | 位置 |
|---|---|
| 波次與正式數值 | `assets/data/levels/frontier.tres`、`assets/data/towers/`、`assets/data/troops/ravager.tres` |
| 生命／勝敗／四次獎勵 | `scripts/levels/level_session.gd`、`scripts/levels/definitions/level_definition.gd` |
| 結果、生命及 Boss UI | `scenes/levels/run_status.tscn`、`scripts/levels/presentation/run_status.gd` |
| Boss 能力快照／多目標 | `scripts/enemies/troops/troop.gd`、`scripts/combat/enemy_abilities.gd` |
| 出兵與終止／RNG | `scripts/enemies/spawning/{enemy_wave,wave_spawn_schedule}.gd` |
| 開場商店／帳本事件 | `scripts/cards/shop/card_shop.gd`；原卡面價格快照與交易權威保留 |
| 可選事件記錄 | `scripts/combat/balance_trace.gd`；各正式系統僅在啟用時發事件 |
| 實際戰鬥實驗 | `tests/balance/{laboratory,full_run,counterfactual,rules,defeat_input}.tscn` |
| 策略／預留地圖 | `tests/balance/{policy,holdout}.gd`；保留七策略與原先凍結的地圖 |
| 獨立分析／重現 | `tools/balance/{analyze,report,replay_audit,verification}.py`、JSON manifests、PowerShell runners |
| 模型離線生成 | `tools/assets/build_ravager.gd`，已烘焙模型不需重新生成即可執行 |

原 Phase 1–4 架構仍見 [architectures](architectures.md)、[systems](systems.md)、[Phase 3](phase3.md)、[Phase 4](phase4.md)。未更改有限 Cost 候選、硬性 SHORTEST／NEWEST 資格、整群配額、預覽不消耗 RNG 或固定行程規則。

## 4. 證據與重現

- [基準稽核](balance/phase5_baseline.md)：原始 1074 個載入參數、原始價格／Gold／Boss 依賴。
- [方法](balance/phase5_methodology.md)：事先假設、七策略、凍結 holdout、敏感度及限制。
- [迭代](balance/phase5_iterations.md)：包含無效價格假設、失敗候選、重現差異及否決理由。
- [最終報告](balance/phase5_final.md)：參數、十五波、每項主張的條件／樣本／結果／不確定性。
- [重現指令](balance/phase5_reproduction.md)：Godot 等待方式、參數、seed、Python 與 Matplotlib 依賴。
- [真人驗收](balance/phase5_human_playtest.md)：尚未執行，不能把自動操作當真人結果。

`reports/phase5/independent_results.json` 有 675 筆原始 trace 的獨立重算：432 參考遭遇、144 基準重播、56 能力／交通遭遇、43 完整跑局。重播不是額外獨立樣本。原始 JSONL、log、截圖留在 `.godot/phase5/`，選定 trace/log 壓縮包為 `.godot/phase5/raw_evidence.zip`。`tools/balance/evidence.json` 是選取清單，`raw_manifest.json` 有 SHA-256；追蹤中的 reports 僅保留彙整與四張診斷圖。

主驗證為七策略×兩 seed 的 14 局，加事先保留的四局，均完成；training 漏敵範圍 0–11，holdout Core/307 漏敵15。675 筆帳本／傷害／生命週期可重算，不代表 675 個種子或平衡通過率。原始 72 案例用原 RNG 重播後五項指標全吻合；新 RNG 造成五個迫擊砲結果不同，已標記。

正式遊玩可加 `-- --balance-trace=res://.godot/phase5/human.jsonl --balance-seed=23`。詳細記錄可獨立核算；summary 模式不能完整重算傷害。重開保留舊檔並用新後綴。平常預設不記錄。

## 5. 驗證分類

以 [verification.json](../reports/phase5/verification.json) 的場景、模式及 log 為準，不能把 assertion 數和測試場景數混加。

| 分類 | 本次證據 |
|---|---|
| Current PASS | 29 項目前場景／模式檢查：21 headless、6 既有 rendered 輸入回歸、1 rendered 完整長局、1 rendered 敗北／重開 |
| Current PASS | 獨立帳本675 trace、基準重播72/72；屬資料驗證，不灌入上述29項 |
| Current FAIL | 上述最終回歸集合無未解失敗；敏感度敗北是有效量測結果，仍完整保留 |
| Historical PASS only | 早期 Phase 1–4 未於本次重跑的 suite／release 結果；查原 acceptance 文件，不列本次 PASS |
| NOT RUN | Windows release export、Web wasm／瀏覽器、效能／記憶體、真人、Phase5 波次編輯器互動 |

初輪回歸有六個舊數值／手動步進 fixture 失敗，原 log 保留；實際修正 fixture 後重跑通過，最後重要九項再驗證。沒有為了舊斷言改回正式資源。Phase5 規則有64檢查，包含15波、四次遺物、終局鎖定、敗北排程、Boss 狀態及清理。

Rendered 完整局以真實 viewport 點擊15次開波、四次遺物與重新開始；建造策略仍走 API，不代表逐張拖牌的人類遊玩。敗北 fixture 用正常引擎幀與真實輸入驗證。Compatibility 在 RTX4060 Laptop 執行；sandbox shader-cache 建目錄警告保留，不影響已觀察的截圖／點擊。Editor import 的設定存檔錯誤不能算 editor 驗收。

## 6. 已知限制與下一步

六塔購買角色與後期難度仍只有部分支持。Broadside 全局使用率／有目標時間低；交通對鼠群有收益，但對血法師／硬性選路不保證有利；部分後期波次在14個訓練局都零漏敵，W12 Heavy/11 卻漏11。HP或速度增加20%、全塔同價9的單 seed 探針可敗北，不能稱已找到穩健最優解。普通兵種資源未改，壓力來自編成／重疊／波次速度。

目前停在最終人工接受。請依真人驗收表觀察首波購買可理解性、分流回報、Boss 前搖辨識、W12尖峰與後期是否仍需決策。若修改數值，先記錄工作樹與新配置，不覆寫這次原始證據，不拿 holdout 反覆調到通關後仍稱保留驗證。Phase 5 成果依後續 Git 更新指令提交本機，尚未整合到正式專案。

## 7. 本機 Git 更新核對

使用者後續要求「GIT更新」。當時分支 HEAD 已為 `3fbad09`，包含既有 `origin/main` 合併、流量呈現與兵種圖示更新；這些既有提交不由本次重做。Phase 5 原始實驗仍按原紀錄解讀，不把舊樣本換標為新 HEAD 重測。本次另於整合後工作樹重跑 `balance/rules`，結果 Current PASS，log 在 `.godot/phase5/git-update-checks/balance-rules.log`；`git diff --check` 通過。提交包含 Phase 5 程式、資源、實驗工具、彙整證據及文件，原始大型輸出仍保留在忽略的 `.godot/phase5/`。
