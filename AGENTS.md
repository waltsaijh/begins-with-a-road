# Agent 工作共識

- 2026-12-13 本次 Git 授權：使用者在詢問後回覆「交」，提交並推送先前未納入的敵人圖示（SVG 改 PNG）、四個兵種資源、兩份重新匯入的翻譯檔與兩個標題 SVG（目前未被場景引用）；.claude/、tests/_tmp/ 不納入。

- 2026-12-13 本次 Git 授權：使用者說「commit push main」，提交 bridge.tres 波表調整與本文件並推送 origin/main；第 15 波血法師現為 4 名（四個出生點各 1）。工作區其他圖示、兵種資源與翻譯修改、.claude/、tests/_tmp/ 不納入。下方 Bridge 條目的「未 commit」為授權前快照。

- 2026-12-13 Bridge 使用者逐波微調（取代下方條目的對應數值）：第 7 波盾衛兵 2、士兵 9；第 10 波精銳士兵共 6；第 13 波精銳士兵共 12；第 14 波收藏家四個出生點各 1、破陣兵共 4（兩點各 2）；第 15 波破陣兵四個出生點各 1，移除大型飛翼獸與收藏家。

- 2026-12-13 Bridge 血法師由使用者改定（取代下方條目的血法師設定）：只在第 7 波 3 名、第 10 波 4 名、第 15 波 4 名（四個入口各 1），分散時間與入口出生；其他波沒有。

- 2026-12-13 Bridge 第 1～4 波由使用者指定整波組成（取代下方條目中這四波的設定）：第 1 波重裝兵 2；第 2 波老鼠 10、士兵 3（老鼠保留原數量）；第 3 波盾衛兵 2、重裝兵 4；第 4 波士兵 6，第 5 名士兵出生的同一刻、同一入口加入號角手 1。第 5 波以後不變。

- 2026-12-13 Bridge 波表現行版（取代下方兩條 Bridge 條目的時機描述）：使用者說明需求中的「波」指 ACT，只有「前六波不要有太強的數量提升」指第 1～6 波。第 1～6 波除精銳外每群最多比原版多 1；血法師 ACT 3 起每波 1 名；精銳替換 ACT 4 起（士兵／重裝兵約一半）；飛翼獸第 5 波首次出現（使用者後來改定；原第 4 波那批移到第 5 波，之後各波維持原位置與數量），大型飛翼獸維持原時機；破陣兵只在 ACT 5，兩個輪替入口、第 13／14／15 波每點 2／3／4 隻。修改前備份在 .godot/bridge_backup_20261213/。未試玩、未 commit。

- 2026-12-13 Bridge 波表（使用者兩輪要求後的現況）：以改前版本為基準，士兵／騎士／鼠群／重裝兵／盾衛兵／精銳／偵查兵依血量增量（+5／+4／+3／+2／+1），飛翼獸與大型飛翼獸維持原數量；飛翼獸原第 4、6 波群組移到第 7、9 波。第 4～6／7～9／10～15 波分別約 1/4／1/3／1/2 的士兵與重裝兵一對一換成精銳版。第 3 波起每波 1 名血法師。破陣兵第 5 波起每波兩個輪替入口，每點第 5～9 波 2 隻、10～12 波 3 隻、13～15 波 4 隻。上一版曾在 16:41 被 git stash 收起（提交 3a08309），本版已含其內容。只做資料驗證，未試玩、未 commit。後續以自動玩家（generalist、種子 11／23）對照：防線 20 新版第 5／7 波失守（改前第 8／7 波）；防線 999 前七波扣防 60／19（改前 20／16），四組都在第 15 波敗給攻城巨獸。自動玩家偏弱，只作相對比較。

- 2026-11-30 Web 整合。本地 checkpoint `d978de4` 合入 `origin/main` 的 `86e5ba3`，保留兩邊的效能優化與遠端塔數值。弩箭教學依正式射程驗證縱向五格與橫向一格。法術瞄準指示獨立預熱，穿過城堡仍可見。最終 ZIP、Chrome 軟體 WebGL、headless 回歸及原始紀錄位置見[整合量測](reports/web_chrome_itch_2026-11-30.md)。

- 2026-11-30 Chrome／itch.io 試玩版。Web 匯出去除 45 個建模來源 GLB 與 9 個舊 Slice A 引用資源，圖鑑高精度模型按需載入。流線／爆炸預熱在繪製一幀後收起，滿血無狀態敵人略過 HUD 投影。燈火改用局部亂數，開場 RNG 回歸通過。Shift+F8 可在遊戲 iframe 擷取幀時間，發行 ZIP 由 `tools/web/package_itch.py` 製作。Intel UHD 的硬體短測在引擎初始化沒有心跳時停止，後續只用軟體 WebGL 驗證。數據、最小復驗及發行限制見 [檢視報告](reports/web_chrome_itch_2026-11-30.md)。

- 2026-12-01 Highroad 六幕波表：使用者要求參考 frontier 與 highroad ACT 1，把 highroad 改為循序漸進的 6 ACT（每幕 3 波），最後一幕比 frontier 最後一幕難一些；horn_player 與 rat_collector 須在 ACT 3、4 出現，ACT 2 之後加入並排出現的敵人。保留使用者的 ACT 1 兵種與速度 2.5；使用者後來自行把 ACT 1 每波獎勵改為 80 金。ACT 2～6 移速原為 2.6→3.0（後改為比照 frontier，見本條後段）；獎勵 80/70/60、50/45/40、35/30/30、20/20/15、10/10/0（現行塔價 30～50 金，舊的 8～10 金數字已過時）。並排以 WaveSpawnGroup.batch_size 2～3（同一刻出生）表示，從 ACT 3 起使用。ACT 3 號角手與鐵籠收藏家首登場，ACT 4 兩者再出現並加入精銳士兵／精銳重裝／大型飛翼獸，ACT 6 第 3 波含攻城巨獸。新入口：ACT 1（原設定）與 ACT 3 結束後。產生腳本 tests/_tmp/build_highroad.gd（存檔後用 tests/_tmp/restore_uids.py 還原檔頭 UID）。驗證用本機自動玩家 tests/_tmp/play_run.tscn（由 tests/balance/full_run.gd 複製，加入新入口選擇、特殊事件、基地升級與法術施放）；同時修正 tests/balance/policy.gd 遇到法術牌時 card.tower 為 null 的錯誤。防線 999 下 generalist 每 ACT 漏怪合計：highroad 5／12／15／22／39／56，frontier 最後一幕 33（highroad 最後一幕約 1.7 倍）。ACT 1 改 80 金後，為緩和 ACT 1 結束新入口出現後的衝擊，ACT 2 第 1 波降為 soldier 6／heavy 1／bloodmage 1，第 2 波降為 rats 12／winged 4／rook 1。正常防線 20、種子 11／23／37：highroad 第 7／6／7 波失守，frontier 第 9／9／7 波；兩關的漏怪都集中在新入口出現後，主要是自動玩家不會為新路重新佈防。自動玩家弱於人類，結果只作相對比較；未做人類試玩。本輪未 commit／push。使用者之後要求 highroad 移速比照 frontier，六幕改為 1.25／1.3／1.35／1.45／1.5／1.55（含使用者的 ACT 1）。對照實驗（同一張新地圖、防線 999）：快速 2.5～3.0 總漏怪 174，慢速 299；慢速時鐵籠收藏家停留較久、召喚更多老鼠（同波出生數多 10～17），故把 ACT 4～6 中 2～3 隻收藏家的波次各減 1（ACT 3、4 每幕仍有號角手與收藏家），但重跑後總漏怪 328、各幕 0／16／59／66／93／94，沒有改善，自動玩家漏怪主要來自沒有為新入口佈防，單次結果雜訊大。慢速＋減收藏家版防線 20、種子 11／23／37 為第 7／6／7 波失守。使用者另在編輯器改了 scenes/maps/highroad.tscn（起點移到 x −2.5、道路格增減），以上慢速結果都是新地圖。之後依使用者要求把 ACT 5、6 每組敵人約減 30%（保留最後一波攻城巨獸）。防線 999、兩個種子：highroad 各幕漏怪 0／16／55／83／92／88 與 0／22／54／56／35／63，frontier（種子 23）0／6／6／28／37；最後一幕約為 frontier 的 1.7～2.4 倍，但種子間差異很大，且 ACT 3、4 已明顯高於 frontier 同期。使用者看過結果後要求退回這次 ACT 5、6 的 30% 削減、保留原數量；目前 ACT 5、6 為削減前版本（含收藏家減量），減量版的漏怪數字已不適用。

- 2026-12-11 使用者要求「把波次設定完全 overwrite 成 sandbox 的數值」：assets/data/levels/ 全部與 origin/experiment/routing-sandbox 逐位元組相同（highroad.tres、tutorial.tres 以 sandbox 版覆蓋；bridge、frontier、lantern_pass 本來就相同）。這會取消本機的 Highroad 一般兵加量（士兵／騎士／鼠群／重裝兵 ×1.0→1.3，ACT 2～6 多個群組少 1～7 隻，例如 ACT 6 第 2 波 quickfeet 20→15、ACT 6 第 3 波 heavy 13→10、ACT 4 第 1 波 rats 30→25），以及先前合併時取 sandbox 的兩處重裝兵數量；兩者從此一致。tutorial.tres 的本機未提交差異只是編輯器重新存檔（補 UID、省略預設值），傾印前後波次資料相同。覆蓋前的 highroad／tutorial 備份與前後波次傾印在 .godot/wave_overwrite_backup_20261211/。要找回加量版可用該備份或 git 歷史 4d7e806。

- 2026-12-11 使用者要求「合併 sandbox」：origin/experiment/routing-sandbox 的 c540569（首領登場、事件寶石擺放、路線與關卡遭遇、Breaker 兵種）以合併提交 e8c6cce 併入 feat/life-quality-changes（未 push）。衝突處理：enemy_wave.gd 兩邊都保留（difficulty 變數與 _update_boss_approach）；card_names 兩份 .translation 取 sandbox 版後由 Godot 依合併後 CSV 重新匯入，1354 個語言值逐條與 CSV 一致；highroad.tres 兩個重裝兵 enemy_count 衝突（本機一般兵加量 7／預設 10，sandbox 5／7）取 sandbox 數值，其餘一般兵加量保留，若要回到加量版為 7 與 10。本機未提交的卡頓優化先備份（.godot/merge_backup_20261211/）、只還原重疊的 5 個檔案、合併後三方套回；event_road_builder.gd 衝突處把 sandbox 新的 propose 邏輯（備選路與 _branch 分支）改寫進 start／step 分段版本，分段與一次算完結果一致（ahead_check 通過）。回歸通過：boss_arrival、events、act_spawn_expansion、wave_spawn_groups、commander_spells、game_audio、balance/rules、tile_animation、level_hud、road_flow_preview、build_undo、relics/rewards、level_selection。tests/levels/wave_expansion 失敗（Frontier 新入口改為第 4、10 波、事件第 2、5、8、11 波，測試仍期待第 5、10 波），是 sandbox 資料改動造成，未改測試。

- 2026-12-09 合併後速度量測（桌面 RTX 3050，tests/_tmp/perf_suite.sh；new＝目前工作樹，base＝同一版本但 scripts 的未提交優化換回 HEAD d1520f1）。完整 Highroad 六幕各一次：new 戰鬥平均 7.6 ms、>33 ms 7／15958 幀、>50 ms 3；base 6.9 ms、3／16643、1；優化未改戰鬥每幀工作，差異視為雜訊。各 ACT 平均 6.5～8.8 ms，ACT 5～6 的 P95 約 10～12 ms。新入口確認幀（各兩輪、每輪 6 次）平均 base 73／68→new 48／49 ms，最大 86／78→59／62。波末視窗最長幀平均 base 35／32、new 30／33 ms（今天差異在雜訊內）；選擇後 base 22／21、new 19／22；倒數期間相同、無超過 33 ms。本日整體明顯快於 12-08 同機數字（戰鬥約 12 ms），跨日不可直接相減。未測 Web。

- 2026-12-09 使用者要求「先 pull」：feat/life-quality-changes 快轉到 origin/main d1520f1（PR #29：基地受傷回饋、道路預覽、入口搜尋改用正式路線格並可重用灰色地塊）。本機未提交的重疊檔案先備份（.godot/pull_backup_20261209/）、快轉後三方套回，未用 stash；僅 spawn_expansion_planner.gd 衝突，保留上游搜尋規則與本機 start／step 分段。分段與一次搜尋結果一致，events、act_spawn_expansion、road_flow_preview、wave_expansion、balance/rules、level_hud、tile_animation、build_undo、relics/rewards 通過。origin/experiment/routing-sandbox 的 c540569 尚未進 main，未合併。卡頓量測數字是合併前的版本，未重跑。未 commit／push。

- 2026-12-08 新入口確認卡頓：本機 tests/_tmp/entrance.tscn（Highroad 第 3、9 波後確認新入口）拆解，提交呼叫只要 3～7 ms，卡的是同幀延後的 TileVisuals.sync（24～70 ms），其中路面網格即時生成 11～45 ms（每個約 1 ms）。RoadSurface 新增 reserve()／build()：reserve 只登記 library id，build 才生成網格；item() 行為不變（選圖預覽、主選單沿用）。TileVisuals 同步時只 reserve，落下中的格子輪到出現時才生成，落定版本在 _settle 才生成，分散到落地動畫裡。前後交錯各兩輪、每輪 6 次提交：提交幀平均 73／70→49／51 ms、最大 98／90→59／68 ms，之後 150 幀平均約多 1 ms、沒有新增慢幀。剩下的是同步本身、同幀第二次 layout_changed 同步（6～12 ms）與路網重建通知，未處理。落地期間與落定後每格都有網格；tile_animation、road_refinement rules／depth_flow／bank_contact、construction/regression、act_spawn_expansion、wave_expansion、events、build_undo、road_flow_preview、balance/rules、level_selection、boss_arrival、tutorial/intro 通過。未測 Web、未 commit。

- 2026-12-08 分散波末工作：使用者要求把波末尖峰分散到多幀。(1) 新入口候選搜尋（原 28～89 ms）與事件新路搜尋（約 24 ms）改在開波 1.5 秒倒數期間分段先算（SpawnExpansion／SpecialEventManager.prepare_ahead，planner 與 EventRoadBuilder 改為 start／step，generate／propose 同步介面與結果不變）；以 RoadConstructionSearch.state_key 驗證地圖未變，不符就照舊當場重算。(2) 遺物選項與狀態同幀確定，卡片元件延到下一幀建立；choose() 在卡片未建好時先建，避免卡住。桌面 wave_end 量測（自動擊殺全部敵人跑完整 Highroad，前後各兩次）：波末視窗最長幀平均 61／66→48／51 ms，第 3 波末約 102～127→34～44 ms；選完遺物出現新入口約 104～188→80～101 ms，剩下的是確認新入口時的道路提交與路網重建（未處理）；倒數期間沒有明顯變化。雜訊大，單一波次可達 120～195 ms。events/regression、act_spawn_expansion、wave_expansion、balance/rules、level_hud、road_flow_preview、build_undo、relics、tutorial、ui_slice_a/hud 通過；level_flow 18、level_teardown 1、relics/input 2 項與未修改版本相同（既有）。未測 Web、未 commit。

- 2026-12-08 單幀尖峰分析（只量測、未改程式）：本機 tests/_tmp/spike_lag.tscn 逐幀分段（引擎前段／節點 process／延後呼叫／Timer／Tween／刪除／繪製）跑三輪完整 Highroad。可重現的尖峰都在波末轉場：特殊事件視窗約 24 ms、_prepare_wave 16～19 ms、遺物視窗約 13 ms、延後的 UI 版面 9～21 ms、下一幀 WaveFlowPreview 最多 34 ms、最後一波結算 40 ms，合計單幀約 40～70 ms。戰鬥中超過 36 ms 的幀每輪約 1～9 個、位置每次不同，有些發生在遊戲邏輯之前（引擎／驅動停頓），有些是測試自動玩家施法，沒有找到固定的遊戲成因。先前第 5 波 114 ms「推測新兵種首次出現」是錯的，該時點是第 5 波結束跳出特殊事件。另開波倒數 1.5 秒內 LevelSession._advance_wave_start 每幀約 3 ms（時間軸更新）。

- 2026-12-08 零件合批實驗：使用者要求深入分析並問塔能否用 MultiMesh 縮成 1 draw call。第 16 波普查 364 個網格中敵人 147（27 隻，Art G 敵人沒有 GPU 合批）、塔 156（19 座）。實作 scripts/combat/rendering/part_batches.gd（相同網格共用 MultiMesh，接在敵群與 TowerMap），畫面逐像素一致、draw call 約 -40%，但幀時間沒有改善：桌面 RTX 3050 凍結畫面交錯量測四種組合中位數 6.39～6.53 ms；Web（內建瀏覽器 AMD，分頁被節流、雜訊大）CPU 中位數 off 23.9、只合敵人 23.7、只合塔 24.5、全開 25.8 ms。合批器本身每幀約 0.9 ms。結論：目前 draw call 不是瓶頸。使用者決定移除，part_batches.gd 與三處接線已還原。單一 MultiMesh 只能重複畫一個網格，全部塔 1 draw call 需要合併網格＋自訂 shader，依本結果不建議。

- 2026-12-08 後期卡頓量測（只量測、未改程式）：本機 tests/_tmp/late_lag.tscn（場景啟動；用 `-s` SceneTree 啟動會提早編譯 event_option_card.gd 而找不到 GameAudio，使事件介面失效）走完整開場預熱後玩完整 Highroad 六幕 18 波，挑戰難度、4 倍速、防線 999、自動玩家每波買 3 張並加 60 金，桌面 RTX 3050 Laptop 實際渲染 1600×900。塔 6→21、場上敵人峰值 5→41。戰鬥平均幀 10～11 ms（ACT 1～4）升到 13～16 ms（ACT 5～6），P95 17→21～33 ms，第 17 波最重（21 座塔，>33 ms 21 幀、最長 54 ms）；draw call 峰值 383→1295，約每座塔 +40～50，隨塔數線性增加，是後期主要成長項。ACT 5～6 的 >33 ms 幀集中在開波約 3.5～4.5 秒、場上 20～30 隻時。單幀尖峰：第 5 波 11.9 秒 114 ms（場上 0 隻，推測新兵種首次出現）、第 18 波 7.1 秒 73 ms（推測攻城巨獸登場）；波末 50～73 ms 出現在 ACT 結束／事件波（3、10、14、16、18）。節點 1161→2354 隨塔數增加，塔數不變的波次間持平（無明顯洩漏），靜態記憶體 121→133 MB，最後一波 149 MB。未測 Web、未深入分析尖峰成因。原始紀錄 .godot/late_lag_run2.log。

- 2026-12-01 波次開始／結束卡頓修正：使用者要求測 lag。本機 tests/_tmp/lag_test.gd 走完整開場預熱後，以 Highroad ACT 6、挑戰難度、桌面 RTX 3050 實際渲染量測。修正前平常幀率穩定（約 6～9 ms、P99 10～21 ms、敵人峰值約 70），但每波固定兩次卡頓：開波約 1.6 秒時 140～478 ms、波次結束時 100～245 ms。根因是執行中反覆掃描資料夾：WaveSpawnGroup.troop 每次經 TroopCatalog.load_path 呼叫 DirAccess／ResourceLoader.list_directory（約 0.4 ms），一次 WaveSpawnSchedule.build 讀數百次，開波排程與波末下一波路線預覽各算一次，單次 115～246 ms；波末商店發牌的 TilePresetCandidate.resolve_preset 同樣每次列資料夾，而且 TilePreset 沒有被引用、每次重新解析（_deal 約 23 ms）。修正：非編輯器且路徑在正式資料夾（res://assets/data/troops／res://assets/data/）時，load_path 直接回傳已載入的兵種，resolve_preset 快取並持有已確認存在的 TilePreset；編輯器與測試資料夾仍保留刪檔檢查（troop_resources／tile_presets 的刪檔測試依此通過）。build 降到 3～6 ms，發牌降到 1～2 ms。修正後最長一幀：1 倍速 34～66 ms、4 倍速 32～46 ms，開波尖峰消失，波末剩約 40～66 ms 單幀（其餘為等級轉場與新卡面首次繪製，各數毫秒，未再處理）。card_shop 的「Card faces added a redundant hover tooltip」與 cards.tscn 兩項在還原快取後同樣失敗（既有）。未測 Web。本輪未 commit／push。
- 2026-12-01 本次 Git 授權：使用者說「如果ok了請 commit」，授權在 feat/life-quality-changes（已快轉合併 origin/main 4d69e3b）提交本聊天累積的敵人機制調整、挑戰難度、Highroad 一般兵加量、桌面與 Web 卡頓修正及相關翻譯／文件；不 push。使用者在編輯器改的法術資源、rook.tres、intro.tres、tutorial.tres 與攻城巨獸近戰傷害 28→50 不納入；.claude/、tests/_tmp/ 為本機檔。下方各條「本輪未 commit／push」為授權前快照。
- 2026-12-01 本次 Git 授權：使用者說「commit push」，授權提交波末卡頓第二輪（road_flow_forecast.gd、wave_flow_preview.gd）與 AGENTS.md，正常推送 feat/life-quality-changes；編輯器改的法術、rook、intro、tutorial 與攻城巨獸近戰 50 不納入。
- 2026-12-01 波末卡頓第二輪：使用者要求繼續降低波末卡頓。桌面逐幀拆解（物理／process／繪製，並在關卡每個子節點後插入計時探針）顯示波末卡頓幾乎全在 process：wave_finished 事件處理（card_shop 發牌 5～11 ms、level_session 轉場 5～6 ms、card_placement 約 2 ms），其後同幀的延後呼叫／UI 版面約 6～11 ms，以及 WaveFlowPreview 進入準備期立即重算下一波預覽約 33 ms（排程 2.5～5、RoadFlowForecast.from_pending 8～10、入口提示約 3、流線繪製 13）。修正：(1) RoadFlowForecast.from_pending 先把同一 origin／兵種／路線的敵人合併計數，每條不同路線只走一次並加上人數，字典插入順序與逐隻走訪相同；(2) WaveFlowPreview 原本重算區塊與候選區塊在同一幀各呼叫一次 _render_filter（流線網格與相位表重建兩次），改為重算後只由候選區塊在下一幀繪製一次；(3) 剛進入準備期的那一幀（_settle）不重算，與發牌／手牌刷新錯開。桌面波末最長一幀：第 1 波 78～118→約 32 ms（拆成兩三幀各約 15 ms process）、第 2 波約 27 ms。曾嘗試讓 LevelSession 的波次轉場一律延到下一幀（沿用等砲彈落地的 _process 路徑），level_flow／wave_expansion／act_spawn_expansion 逾時、level_hud／level_teardown 新增失敗，且暫停時可能永遠不轉場，已撤回，轉場維持同幀。回歸：road_flow_preview 0、road_flow_continuity 0、card_drag_placement、construction/regression 54、synergy/routing 272、depth_flow --verify 5128、balance/rules 72、boss_arrival、events 295、act_spawn_expansion、build_undo、level_hud、wave_expansion、wave_spawn_groups、relics/rewards、loyalty、tutorial intro／variants／campaign_balance 通過；level_flow 18、bridge_waves 3、card_shop 1、level_teardown 1（Normal completion）、defeat_input／synergy/input／tower_tile_editor/input（需實際渲染）以原始程式碼同樣出現（既有）。Web（內建瀏覽器 AMD）一次有效樣本波末 144／77／87 ms，雜訊大；另一次因面板隱藏被節流成約 1 秒一幀，無效。使用者 Brave 重測：波末 138／96／130 ms（上一輪 250／187／144、最初 305／153／125），第 1、2 波約少一半；第 3 波為 ACT 6 最後一波，波末進勝敗結算、不重算預覽，故未變。第 3 波約 7 秒的 50～70 ms 為波次中途（推測攻城巨獸落地），未處理。本輪未 commit／push。
- 2026-12-01 Web 卡頓追修：使用者要求先測 Web。本機匯出 .godot/web_speed（index.html 注入探針，記錄各波 linkProgram 與卡頓幀的 WebGL 呼叫時間；測試用 temp_lag 掛勾只在匯出時暫時加入、匯出後移除），Brave、Highroad ACT 6、挑戰、4 倍速。結果與修正：(1) 波次中晚到 8 個 program（純色兩種 StandardMaterial3D 被點光源照到的一般／instancing 版本、石柱道路點光版本、不透明批次的陰影／深度與無點光版本、兵營癱瘓圖示 Sprite3D），boot.gd 的 _warm_world 在原點光源內外補畫對應網格、MultiMesh、石柱格與同設定的 Sprite3D，三波晚到 program 皆為 0。(2) 第 1 波約 3 秒 600 ms 卡頓為 CPU（當幀 WebGL 不到 10 ms），對上號角後戰鬥 BGM 第一次播放：Web 的 Sample 模式首次播放會在主執行緒解碼整個檔案；GameAudio.prepare_samples() 在 Web 預先註冊戰鬥／平時 BGM、號角與勝利音效，Boot 預熱時呼叫，修正後該處約 70 ms。(3) 波末 125～300 ms 亦為 CPU，桌面逐行計時找到 CardPlacement._refresh_input_state 每次 4～5 ms、波末呼叫多次：card_view 的 selected／turns／phase_enabled setter 值未變仍整張 _refresh，card_hand.set_collapsed 值未變仍重跑排版；改為值未變即返回。桌面波末事件處理 59→15 ms（第 1 波）、40→6 ms（第 2 波），最長一幀 118→78、38→22 ms；第 1 波剩約 60 ms 不在事件處理內，未再處理。回歸：card_drag_placement、deployment_ui 34、rotation_pivot 1148、commander_spells、card_hover_note、placement_feedback 43、base_upgrade_coins 83、build_undo 22、tower_pointer_input 11、pause_navigation、level_hud、startup_loading 通過；cards 2、card_shop 1 為既有，level_flow 18 項與 rotation_hint 逾時以原始卡面程式碼同樣出現（既有）。新版 Web 匯出尚未由使用者重測波末結果。WebGL 的 bindBuffer／bufferSubData 錯誤未調查。

- 2026-12-01 挑戰難度（困難模式）：使用者要求選圖頁的難度選項實際生效，「挑戰」時敵人調整為：士兵 125 HP、騎士（quickfeet）75 HP、重裝兵移速倍率 0.8、盾衛兵護盾仍在時每 1 秒給 3.5 格內其他敵人 25% 減傷 1 秒、鼠群移速 1.5／40 HP、血法師可超額回血最多 50、飛翼獸 75 HP、偵查兵 100 HP 且痕跡加速 40%、爆破手蓄力 0.5 秒、精銳士兵 250 HP、精銳重裝兵移速 0.6、號角手加速 100%／1 秒、鼠群收藏家移速 0.4、攻城巨獸 1800 HP。實作：LevelLaunch.difficulty（"relaxed"／"standard"／"challenge"）由主選單 launch 寫入，重新開始與下一關沿用；LevelSession._enter_tree 交給 EnemyWave.difficulty；EnemyWave._spawn_entry 在 challenge 時呼叫 scripts/levels/difficulty/hard_mode.gd（HardMode.adjust），只改這一隻敵人的 health／speed 與自己的能力副本，波次、收藏家召喚、死亡爆鼠都經過同一入口；共用 Troop Resource 不改，圖鑑／情報仍顯示標準數值。新增 GuardAuraAbility（只在困難模式加到盾衛兵）、Enemy.apply_guard（取最強、刷新時間，take_damage 再乘 1−減傷，顯示 assets/sprites/effects/guarded.svg 盾牌圖示）、Enemy.heal(amount, overheal) 與 HealAbility.overheal。輕鬆難度仍未實作。選圖頁提示 ui.run.prototype_hint 改為「挑戰難度會強化敵人 · 其他選項仍為暫定」，ui.run.construction.challenge 改為「挑戰：敵人全面強化」，新增 enemy.ability.guard_aura。使用者另問收藏家進入基地是否算死亡而放鼠：不會，抵達走 arrived／_on_arrived，死亡爆鼠只在 died，且 _summon_from 要求剩餘路線；已實測抵達時漏怪 1、放鼠 0。本機 tests/_tmp/hard_check.gd 23 項全過。未做人類試玩。本輪未 commit／push。

- 2026-12-01 敵人機制與 Highroad 一般兵加量：使用者認為 highroad 不難，要求以下調整。(1) highroad 的士兵／騎士（quickfeet）／鼠群／重裝兵數量依 ACT 1→6 乘 1.0→1.3（每幕 +0.06，四捨五入；ACT 1、2 的小數量多半不變），其餘兵種不動；以 tests/_tmp/scale_basic.gd 直接改現有 highroad.tres 並還原 UID，configuration_error 為空。(2) 攻城巨獸加 crusher 標籤：兵營士兵（含援軍）走到近戰距離時立即死亡、不接戰；SabotageAbility 新增 until_wave_end，攻城巨獸開啟後癱瘓持續到波次結束、牠死亡也不解除（Tower.apply_disable 新增 outlive_source，波次結束仍由 EnemyAbilities 清除）。(3) TauntAbility 新增 needs_shield（預設 true）：有護盾上限的敵人護盾歸零後不再嘲諷。(4) 偵查兵生命 75、移速倍率 1.25；原本加的 unblockable 標籤依使用者後續要求拿掉，兵營仍可攔截偵查兵（程式保留 unblockable 標籤支援與 text.enemy_codex_text.unblockable，目前沒有兵種使用）。(5) 爆破手癱瘓原為 20 秒，依使用者後續要求改為 10 秒。(6) SummonRatsAbility 新增 death_burst（預設 5）：收藏家死亡時 EnemyWave._on_enemy_died 沿牠剩餘路線一次放出 5 隻鼠，不受存活上限限制（_summon_from 抽出共用）。翻譯：更新爆破手（同時修正舊的 6／1／2.5 秒為現行 3／2／10）、攻城巨獸、盾衛兵、收藏家情報與召喚說明、嘲諷說明（偵查兵情報與兵營特性已還原為原文），新增 text.sabotage_ability.2、text.enemy_codex_text.unblockable／crusher；圖鑑依標籤顯示後兩行。只改動的列重寫，其他列原樣保留。驗證：本機 tests/_tmp/mech_check.gd 全部通過（偵查兵可被兵營攔截、踩死士兵、收藏家死亡放 5 鼠、破盾不嘲諷、整波癱瘓在來源死後持續到清除、一般癱瘓仍隨來源結束）；elite_enemies 89、boss_arrival、balance/rules 72、relics/mechanisms 114、combat/towers、commander_spells、events 295、synergy/routing 272 通過；synergy/combat 的「偵查兵標記腳下地塊」為既有零秒步長失敗。未做人類試玩、未重跑自動玩家。本輪未 commit／push。

- 2026-12-01 本次 Git 授權：使用者確認推送清單後說「推吧」，授權提交 Highroad 六幕波表與地圖、兵營士兵改用敵人血條（刪除 face_camera.gd）、tests/balance/policy.gd 與 tests/synergy/visuals.gd 修正及文件，快轉推送到 origin/main。法術資源、tutorial.tres、兩份 translation、relic_card.gd.uid、.claude/、tests/_tmp/ 不納入。下方「本輪未 commit／push」為授權前快照。

- 2026-12-01 兵營士兵改用敵人同款血條：使用者要求我方兵營單位用同款敵人血條。friendly_soldier.gd 不再建立 3D 血條網格，改加入 friendly_status 群組、提供 health_ratio() 與 bar_anchor()，生命比例改變時呼叫狀態層 wake()；enemy_status_overlay.gd 在畫完敵人後以同一個 2D MultiMesh 批次畫士兵血條（同框線、同 Health 顏色、同 opacity 0.45、滿血隱藏），死亡或隱藏的士兵不畫。狀態層在沒有敵人但仍有受傷士兵時保持更新；敵群清空時渲染器仍先停止狀態層並要求重畫一次，若還有受傷士兵狀態層自行恢復。face_camera.gd 已刪除（下方 11-30 兩條的 face_camera 描述為歷史）。tests/synergy/visuals.gd 的友軍血條檢查改為驗證 health_ratio 與群組。enemy_status 0 失敗、combat/towers、tower_integration、commander_spells 通過；synergy/visuals 的偵查兵痕跡 2 項失敗在未修改的 HEAD 同樣出現（既有）。實機截圖 .godot/test-results/preview/soldier_bars.png。本輪未 commit／push。

- 2026-11-30 兵營血條閃爍：使用者回報偶爾出現短暫的綠色橫條閃爍。原因是材質合併時兵營士兵血條改用 face_camera.gd 每幀轉向相機，但士兵的轉向在 BarracksSystem._process 的 unit.advance() 更新；血條若先轉向，那一幀就繼承士兵新的朝向而歪掉。face_camera.gd 改為 process_priority 1000（在同幀所有一般節點之後執行），並在 _ready 立即轉向一次（新生／重生士兵第一幀不歪）。本機量測 900 幀、3600 次血條檢查：修正前 32 次未正對相機，修正後 0 次。依使用者要求與使用者在編輯器修改的 scenes/maps/highroad.tscn（新增／移除格子含石柱 14／16、終點移到 (15,8)、起終點轉向；highroad.tres 的 configuration_error 為空）一起提交，未推送。

- 2026-11-30 援軍瞄準錯誤修正與空艇間隔：選援軍卡、游標在道路外時，spell_aim.gd 的 `spell.targets_in(...) if legal else []` 把無型別 [] 指派給 Array[Node3D] 而報錯；改為先宣告有型別空陣列、合法時才填入。瞄準道路外實測不再報錯，commander_spells 0 失敗。同時提交使用者把 broadside.tres 的 attack_interval 由 2.0 改為 0.5 秒（傷害 5 不變）；未重跑平衡測試。依使用者要求一併提交並推到 origin/main。

- 2026-11-30 弩砲數值調整：使用者自行修改 assets/data/towers/ballista.tres（傷害 30→50、間隔 1.4→1.8 秒）、ranges/ballista.tres（前方射程 4→5 格）與 attacks/ballista.tres（巨箭 bolt_length 2.0、bolt_width 0.1，只影響外觀），三檔另有 Godot 補上的 UID。比照空艇提交並推到 origin/main，其他本機改動不納入。未重跑平衡測試。

- 2026-11-30 空艇數值調整：使用者自行修改 assets/data/towers/broadside.tres，單發傷害 8→5、attack_interval 1.0（預設）→2.0 秒；ranges/broadside.tres 與 broadside.tres 另有 Godot 補上的 UID。使用者要求提交並推到 origin/main，只納入這兩個檔案與文件數值，法術、highroad、tutorial.tres 與 translation 的本機改動不納入。未重跑平衡測試。

- 2026-11-30 本次 Git 授權：使用者要求「推到遠端 origin main」，授權把 feat/life-quality-changes 目前的提交（材質組合統一、shader 合併、點光源預熱、開場相機固定寬度、合併 origin/main 82caff6 與 tower_range 預熱）以快轉方式推送到 origin/main，不強制推送、不開 PR。合併上游時 unit_range 採用上游的 tower_range shader，Boot 預熱同時把 tower_range.tres 加入 _warm_world 的面片材質，避免第一次點選塔時才編譯；tutorial/demonstrations 的示範循環／看門狗失敗在乾淨的 origin/main 同樣出現（既有）。使用者自己改的 assets/data/spells/*.tres 與 scenes/maps/highroad.tscn 不納入；.claude/、tests/_tmp/、build/ 為本機檔。

- 2026-11-30 本次 Git 授權：使用者要求「commit 但別 pr。git pull origin main」，授權在 feat/life-quality-changes 提交材質組合統一、shader 合併、點光源預熱與開場相機固定寬度及相關測試／文件，之後合併 origin/main；不 push、不開 PR。使用者自己改的 assets/data/spells/*.tres 與 scenes/maps/highroad.tscn 不納入；.claude/、tests/_tmp/ 為本機檔不提交。下方「本輪未 commit／push」為授權前快照。

- 2026-11-30 點光源預熱與 Web 量測：使用者要求把第一波才編譯的 program 補進預熱。在 Web 匯出頁以 linkProgram 探針比對完整 shader 原始碼，晚到的是 solid_color 被 OmniLight（迫擊砲落地光、夜間火把／塔燈）照到的版本，一般與 instancing 各一。boot.gd 的 _warm_world() 加一盞不投影、範圍 1.2 的 OmniLight，旁邊放一般網格、方塊與敵群格式 MultiMesh（顏色＋custom data）；GridMap 道路須在光源範圍外，以保留 instancing 無光版本；光源在敵人預熱前立即 free()。另一原因是開場正交相機原本固定高度，F12 停靠讓畫布變窄時，預熱場景左右兩端被裁出畫面、不會繪製；boot.tscn 相機改為 keep_aspect 寬度、size 14.2（16:9 時取景約同原本）。使用者 Chrome（AMD 內顯／ANGLE）結果：主選單前 19.1 秒、79 個 program，進關卡與第一波 0 個新 program（原本第一波 2～6 個、最長一幀 4.3 秒），準備期與第一波都約 144 fps、最長一幀 14 ms，link 等待共 12.5 秒（原本約 17～18 秒）。內建瀏覽器 500×900 窄視窗也確認四種 solid_color 版本都在開場編譯；石柱 pillar_fade 多一個點光版本。startup_loading 仍只有既有的 RNG 一項失敗。量測工具（tests/_tmp/temp_speed.gd、.godot/web_speed 的探針頁）為本機暫存。本輪未 commit／push。

- 2026-11-30 材質組合統一與 shader 合併：使用者要求不合規的 StandardMaterial3D 都改成兩種允許組合、能合併的 shader 都合併，並截圖比較前後。腳本中的發光件改用 SolidMaterials.transparent（alpha 1），加法光暈改 alpha 混色、no_depth_test 改一般深度測試（保留 render_priority），一般材質改 opaque；兵營血條的 billboard 改用 scripts/combat/rendering/face_camera.gd 每幀轉向相機；upgrade_feedback／boss_impact／vertex_marker 場景材質改成允許組合，未被引用的 road／stone_side／stone_top.tres 刪除。遠方島嶼併入 pillar_fade（haze／bob／cloud_shadow_amount uniform）、主選單雲層併入 cloud_layer（horizon／star uniform），distant_island.gdshader 與 menu_cloud_layer.gdshader 刪除，Boot 預熱不再畫島嶼。外觀差異：光暈不再疊加提亮、特效會被模型擋住、overlay 會乘上模型頂點色（升級閃光改暖白 (1, 0.9, 0.6)）。前後截圖在 .godot/test-results/rendering/material_merge/。詳見 docs/systems.md「材質組合與 shader 合併」。本輪未 commit／push。

- 2026-11-30 六塔展示模型與特色追修：展示改讀正式塔牌配方的塔體／朝向／模型偏移，避免空配方退回單格舊模型；起終點改用正式營帳／城堡元件。迫擊砲依序密集士兵六名、獵犬四名、飛行獸四名，介面顯示當前組別；弩箭兩座相反朝向對照完整來敵路段與空射界；舷砲兩側道路同時出兵；兵營加入飛行獸與無法攔截說明。教學與圖鑑共用。headless demonstrations 240、variants 138 通過，正式模型路徑、迫擊砲同幀範圍傷害／對空限制、雙側砲擊與朝向覆蓋均驗證，1306 個翻譯值一致。原失敗與退出清理警告保留於 .godot/test-results/tutorial_revision/demo_models_*.log；本輪未跑 GPU，未 commit／push。

- 2026-11-30 教學試玩修訂：基於 8d0b649，未 commit／push。六塔展示改少量移動敵軍沿窄路循環，交叉火力四入口＋中央環路，明確端口讓各路都經過射程。沿用正式單位點選／詳情；移除轉向按鈕，觀看前與中途均可略過。基地／入口介紹用鏡頭帶看，聚光燈僅對操作目標，對話依情境變換寬度與位置並避讓目標。第二波前不常駐重看入口，改由進度→防禦塔開啟獨立 viewport 展示，保留原關卡暫停、鏡頭與倍率。修正道路預熱節點跨展示殘留、離場後 deferred 導航／地塊更新、命中火花跨世界路由；道路 shader 補資料就緒／邊界檢查，攻擊 Mesh 重用 RID。舊 renderer 殘留 [1,2,3,4] 已 headless 重現。最終 headless 展示 213、教學 95、分支／版面 138、單位檢視 101、撤回 19、轉場 15 項通過，中英 1300 值一致。玩家回報哨塔久留凍結、第二波準備放側舷砲後凍結退出；事故原生堆疊在 NVIDIA OpenGL，尚未證明根因。經使用者授權僅跑一次單視窗 GPU 哨塔短測，30 秒外部 watchdog 停止，取得約 26 秒／第三批敵人、資源穩定且未新增崩潰紀錄，沒有完成標記，不算 PASS；未再跑 GPU。原始事故、失敗與 JSONL 都留 .godot/test-results/tutorial_revision/，操作及完整驗證見 docs/tutorial_campaign.md、tests/tutorial/README.md。保留既有圖鑑五項 PNG 圖示假設失敗與退出清理／Editor Safe save 警告，未改圖示規格、驅動或系統設定。
- 2026-11-30 同步授權：依使用者要求同步本地與遠端，目前第一關改版先保存為 76cd643，再合併 origin/experiment/routing-sandbox 65a007e（已包含 main a61f32e），正常推送目前分支；保留遠端新城堡／營帳／兵營守衛／美術／預熱及本地六波教學。三份 stash 與另一個 main 工作樹不動。下方未 commit／push 為歷史快照。

- 2026-11-30 第一關重設：基於 fe4e254 本機實作，未 commit／push，保留使用者原有 Frontier 空值移除。tutorial ID 保留，改為「雲海警報」兩幕六波；F6 scenes/levels/first_campaign.tscn。完整／略過同資源，首波護衛＋射擊，波後補足正式採購預算92及三張施工卡，六塔真實示範、撤回、五塔升級、新法術、遺物／新入口／事件與普通結算。舊刷新無條件回 BUY_NEW 改為成功交易／持牌狀態，價格只取 TowerDefinition。headless 流程94、分支／輸入／版面137、轉場15、自然戰鬥29、撤回19、右鍵11、事件295及商店／法術／焦點／目錄通過；自然六波剩8HP，翻譯1292值一致。拖放以實際時間上限重跑通過，原 fixed-fps 四項失敗保留；既有跨關 result_actions 因 Bridge Start2 非道路格及末關舊假設仍失敗，場景／讀取器與 HEAD 相同，本輪未改。部分退出清理及匯入 Safe save 警告保留，未跑 GPU／Web。完整設計、命令與限制見 docs/tutorial_campaign.md。

- 2026-11-30 本次 Git 授權：使用者要求「git pull origin main，如果 ok 的話請 pr」（PR #19 已合併）。授權在 feat/life-quality-changes 提交本聊天累積的石柱調色盤、開場預熱補齊與敵人代表合併、Art G 改用 solid_color、mesh_library UID 修正及相關測試／文件，合併 origin/main 後推送並開新 PR 到 main。合併 origin/main（ff7c5b7）時只有 AGENTS.md 衝突（兩邊條目都保留）；上游新增的 Art G 攻城巨獸、五種菁英兵與兵營守衛仍引用 art_g_material，已以同一 graded() 轉成 solid_color（42 個網格從上游原檔各轉一次、10 個場景改引用），build_ally_guard.gd／build_elite_enemies.gd 也改用 ArtG.graded 與 SolidColor。合併後 startup_loading 的「Startup preparation consumed gameplay RNG」來自上游號角手／鼠群收集者代表（拿掉世界預熱仍出現），未修；level_flow 17 項同 main 既有。編輯器重新存檔造成的兵種排序與 .translation 差異已還原；使用者在編輯器改的法術資源與 highroad.tscn 不納入本次提交。.claude/、tests/_tmp/ 為本機檔不提交。

- 2026-11-30 Web 開場量測與 Art G 改用 solid_color：使用者要求查開場變慢並統一 shader。在匯出頁面以探針包住 WebGL linkProgram 計數（AMD 內顯／ANGLE）：舊版（HEAD e823f2d）開場到主選單 67 個 program、進教學關再 39 個（合計 106）；新預熱版開場 104 個、進教學關只再 5 個（合計 109）。預熱只是把約 35 個 program 從進關卡搬到開場，總量不變；逐步計時在此面板雜訊達 2～5 倍，只能看 program 數。開場分項：引擎與介面 20、solid_color（含陰影）14、道路 GridMap instancing 10、遠方島嶼 7、cloud_layer 11、cloud_mist／road_flow／placement_ground／tutorial_hologram 各 5、石柱 3、攻城巨獸 StandardMaterial3D 6、主選單 12。關掉開場太陽陰影沒有更快。Art G 敵人改用 solid_color：build_enemy_art_g.gd 把原 enemy_muted 的調色（飽和 0.45、對比 0.6、提亮 0.13、tint）以 graded_color() 烘進頂點色，並寫入 CUSTOM1＝(0.9, 0)（粗糙度 0.9、無高光）；既有 51 個網格已轉換、18 個場景改引用 solid_color.tres，enemy_muted.gdshader 與 art_g_material.tres 已刪除；敵人代表那一步從約 6 個 program 降為 2 個。預熱面片與島嶼改為不投影（與遊戲一致）。startup_loading 0 失敗。本輪未 commit／push。

- 2026-11-30 開場預熱補齊：使用者要求補上缺少的預熱並合併重複的敵人預熱。enemy_render_signatures.gd 新增 TRANSFORM_ONLY_SCRIPTS（目前 miniature_enemy.gd，只改節點 transform），這類腳本不再讓場景被視為不可合併，九種 Art G 敵人合併為一個代表，開場敵人預熱從 10 輪降為 2 輪（soldier＋ravager）。boot.gd 新增 _warm_world()：一個 GridMap 畫道路與柱子道路（solid_color／pillar_fade 的 instancing 版本）、一座石柱、一座遠方島嶼，以及從 cloud_layer／road_flow_renderer／card_preview 場景取出的材質與教學 hologram 材質的面片，畫兩幀後釋放，資源交給 DisplayWarmup.retain_resources 保留，開場工作量 +1。boot.tscn 的 Sun 補上與 main.tscn 相同的陰影設定（shadow_enabled、opacity 0.62、blur 1.4、normal bias 1.2、mode 0、距離 90），原本開場沒開陰影，編出的 shader 版本與關卡不同。tests/menus/startup_loading.gd 改為驗證不漏掉任何繪製組合、Art G 合併成一個代表、保留世界資源；0 失敗（先前記錄的 3 項關卡重用失敗也消失）。本輪未 commit／push。

- 2026-11-30 石柱進 GridMap 調色盤：使用者在 GridMap 編輯器看不到石柱可擺。mesh_library.tres 新增項目 14／15／16（stone_pillar_tall／grove／ruin，直接引用石柱 .res；由 build_stone_pillars.gd 寫入），TileConstants.MOUNTAIN_SCENES 對應石柱場景；TerrainLayout.extract_mountain_cells() 在 read() 開頭與 LevelSession 複製格子前把這些中心格換成石柱節點（保留格子旋轉）並清空，所以畫格子與實例化子場景兩種擺法等價，遊戲地圖與 RoadSurface 不會讀到這些項目。terrain_mountains 新增調色盤擺法回歸（18/18）；tile_placement 改為期望 14＋3 項，但它在第 17 行（main.tscn 地塊數 ≠ 24）就已失敗，屬既有問題。本輪未 commit／push。


- 2026-11-30 分支整合：依使用者要求合併遠端 main 與 experiment/routing-sandbox 並同步目前本地工作樹；以 sandbox 91c1c86 合併 origin/main 635b73b。保留雙方 AGENTS 條目，CSV 自動合併後由 Godot 重建兩份 translation，1114 個語言值逐一與 CSV 比對相符、雙方 key 無遺失。保留 main 基地遺物／地形障礙／新選單路面／共用敵人色階，以及 sandbox 基地商店／新情報／精銳敵人／撤回及右鍵修復。Godot 4.7.2 headless：撤回 19、右鍵 11、基地遺物 160、地形障礙 14、新敵人 89 全通過；情報試驗場 --verify 通過。Frontier 15 波實際讀取 Boss 最短距離均為 6 格／路長 8 格。主選單回歸停在 GPU frame_post_draw，達有界幀數退出，沒有完成標記，不算 PASS；未跑 GPU／Web。匯入 exit 0，保留 Safe save／退出清理警告，日誌 `.godot/merge-main-*.log`。正常同步兩個遠端分支，不強制推送、不動另外 main 工作樹及三份 stash；先前不合併／未 commit 註記是歷史範圍。

- 2026-11-30 Git 更新授權：提交右鍵誤放／刪塔修正、當回合建造撤回與 Ctrl+Z、頂列圖示、事件獎勵回退及相關測試／文件／翻譯（含編輯器產生的已追蹤 translation）。起始 HEAD=1ca3abc，fetch 後與 origin/experiment/routing-sandbox 同步；正常推送目前分支，origin/main 的另行更新不在本次合併範圍。沿用本輪已完成的撤回 19 項、右鍵 11 項及塔系統 headless 驗證；舊鏡頭測試限制與 GPU 未驗收如以下記錄。不動其他 worktree／stash，不強制推送；下方未 commit／push 為授權前快照。

- 2026-11-30 當回合撤回：準備期新放塔／地形或設施卡記錄 LIFO 建造交易，頂列 Actions 顯示回轉箭頭並自適應寬度，Ctrl+Z 同入口。撤回返還卡牌、還原 GridMap／port_overrides、塔或特殊占格及事件批次獎勵，不退商店金幣；開波與離場清空。僅升級舊塔不顯示入口，有新建造時則依序回退後續塔升級。基地首次達標的塔種快照仍保留既有規則。暫停／商店／事件鎖與轉場禁止撤回。Godot headless build_undo 驗證新塔、外延地塊、連續撤回、Ctrl+Z、特殊地塊獎勵與跨波限制；GPU 排版尚未人工驗收。本輪未 commit／push。

- 2026-11-30 右鍵誤放／刪塔修正：TowerMap 的原型單塔編輯 `manual_input_allowed` 改為預設 false，僅 `tests/combat/towers` 的工具驗證段明確啟用。正式關卡未持牌右鍵不改塔，選牌取消／恢復暫停／關店／波次結束不重新開啟；塔牌右鍵旋轉、法術右鍵取消、右鍵拖曳轉視角保留。新增 `tests/levels/tower_pointer_input.tscn`，經正式 LevelSession 與相機 deferred 點擊路徑重現修正前 5 項失敗，修正後 headless 11 項通過，combat/towers 亦通過。另跑 camera_orbit 出現 6 項卡牌輸入失敗及 line 316 讀取已移除的 `shop.view.entry` 錯誤；以隔離 wrapper 恢復舊旗標後同樣失敗，原測試未改，不列為本次通過。記錄在 `.godot/tower-pointer-*.log`，保留退出清理警告；本輪未跑 GPU／Web，未 commit／push。

- 2026-11-30 本次 Git 授權：使用者要求「git更新 並推送到遠端」，授權提交五種精銳／支援敵人、鼠群移速、號角與鐵籠能力／Blender 模型及來源、相關測試與雙語文件，也包含使用者目前手動調整的 Highroad 波次（收藏家、大型飛翼獸、移速與新增波次）及編輯器儲存的資源／場景 metadata。開始 HEAD=7881553，branch=experiment/routing-sandbox；fetch 後領先追蹤分支一筆、沒有落後。正常推送目前分支並包含先前基地商店／敵軍情報提交；origin/main 另有更新，本次不合併，不操作其他 worktree 或三份 stash，不強制推送。沿用已完成的新敵人 89 項、遊戲時鐘施法及金幣 29 項驗證；使用者新調整的 Highroad 波表尚未另跑整關測試，舊測試限制與 GPU 待驗收仍見 docs/elite_enemies.md。先前「正式波表未加入」與未 commit／push 為使用者編輯及本次授權前快照。快取、引擎、匯出與日誌保持忽略。

- 精銳與支援敵人第一版：新增精銳士兵 200 HP、精銳重裝兵 400 HP／200 盾／0.45 移速、大型飛翼獸 180 HP／1.0 移速／模型 1.4 倍；前三者以現行 Art G 模型變色。號角手 200 HP／0.85 移速，每 5 秒停步吹奏 0.8 秒，單次給 2.5 格內其他敵人 +40% 移速、2 秒；與偵查兵痕跡分開到期、不疊加。收藏家 300 HP／0.7 移速，每 6 秒停步開籠，0.4 秒前搖後每 0.16 秒逐隻召喚五鼠，最後收勢 0.3 秒；鼠群移速改為 1.125。召喚鼠沿收藏家的剩餘原路、由門口跳出，最多每收藏家同時 10 隻／全場 30 隻，不給擊殺金幣，仍計入波次、漏怪與結算。施法隨癱瘓／遊戲暫停凍結，死亡／中止後不再召喚。兩個新模型由 Blender MCP 製作，來源在 tools/assets/blender/elite_enemies/，遊戲外觀在 assets/models/enemies/elite/，沿用共享敵人材質與輕量分件動畫。F6：tests/enemies/elite_playground.tscn（四種配方、觀察模式／實戰、隔離進度）；詳細規格與驗證見 docs/elite_enemies.md。89 項新回歸、一般遊戲時鐘施法流程及金幣 29 項通過；舊 synergy 的零秒步長失敗已用 HEAD 重現，正時間步長的獨立診斷 60 項通過，原檔未改。正式波表未自動換兵種；Godot GPU／Web 待人工驗收，本輪未 commit／push。

- 2026-11-29 本次 Git 授權：使用者要求「更新git」，在 experiment/routing-sandbox（起始 HEAD=2eeb14c）提交目前累積的基地商店入口／基地發牌／塔形進度、商店貼角小弧、新敵人獨立情報視窗與非永久通知、F6 人工測試入口，以及相關教學、雙語資源、回歸及文件。project.godot 僅有 Editor 設定排序改動、數值不變，一併保存。本次只建本機 commit，不 fetch／merge／push，不操作其他 worktree 或三份 stash。提交前 git diff --check 通過，沿用已完成 headless 情報 124、部署 UI 34、商店交易及人工入口 --verify 結果；GPU 未驗收與退出清理警告保留。下方未 commit 註記為實作快照；快取、工具引擎、測試日誌與隔離存檔保持忽略。

- 2026-11-29 情報人工入口：`tests/enemies/intelligence_playground.tscn` 可 F6 執行，開場模擬一種未知敵人，工具提供指定／下一種／三種／重複已知及重設，點基地亦可檢視商店。僅模擬通知來源，沿用正式 LevelSession／情報視窗；不新增實際戰鬥敵人。進度寫到 `.godot/test-results/enemies/intelligence-playground/progress.cfg`，離場恢復原路徑與記憶體快照，不清除正式存檔。headless --verify 已通過通知／視窗／重設流程，原存檔 SHA256 不變；GPU 由使用者 F6 人工驗收，未 commit／push。

- 2026-11-29 商店貼角與新敵人視窗：商店獨立使用 1.5° 外側角（原 4°），右側 8px、底部布局 8px 留白，手牌原弧度不變。敵軍情報按鈕僅在實際出生了圖鑑未解鎖種類時顯示；點擊消除整批通知，獨立視窗共用 ProgressCatalog.enemy_entry 與圖鑑旋轉模型預覽，多種用左右切換。關閉／Esc／點遮罩直接返回，HUD inspection 保留暫停／鏡頭鎖／原倍速，關閉釋放模型。已解鎖敵人跨局不再通知；未看的批次頁仍能由暫停的進度頁查看。此條取代常駐情報按鈕、點擊進度頁與每局重複通知規格。headless 情報／HUD 124、部署 UI 34 與商店交易回歸通過；補償原商店 CanvasLayer 的 5px 位移以避免底角裁切。保留退出清理警告。本輪未 commit／push，GPU 畫面未驗收。

- 2026-11-29 基地商店入口：移除 ShopView/Entry 補給箱與 Root/BaseUpgrade 按鈕，準備期點基地同時顯示原四商品＋刷新牌及符合里程碑的升級硬幣。商品由基地局部 `(0,1.4,0)` 投影逐張飛出，0.38 秒移動、0.045 秒錯開，刷新牌最後；中斷可收合／重開，不重新抽牌。硬幣旁移除名稱、條件及提示文字，僅保留等級與 5／10／15 個塔形圖示，每排五個、完成亮金；已記錄里程碑維持填滿，Lv.4 隱藏進度。效果／發牌頻率仍在 tooltip，原免費升級、塔種快照、商店交易及彩蛋守衛保留。教學改點基地、焦點框追蹤模型投影。此條取代舊補給箱／基地只開升級的入口描述。headless 基地 77、部署 UI 28、教學／拖放／法術通過；交易測試更新舊 0.4 秒固定等待以配合逐張發牌後通過，原失敗日誌保留。GPU 未驗收，未 commit／push。
- 2026-11-30 本次 Git 授權：使用者要求「pr 到 main」，授權在 feat/life-quality-changes 提交目前累積的新敵人色塊明暗、選圖預覽／主畫面新路面、舊 tile 刪除、石柱綠頂與遺跡款改石頂、Frontier 移除石柱及相關測試／文件，推送該分支並開 PR 到 main（前一個 PR #13 已合併）。.claude/、tests/_tmp/ 為本機檔不提交。下方「本輪未 commit／push」為授權前快照。

- 2026-11-30 Frontier 移除石柱：使用者要求「git pull origin main」並移除 Frontier 的兩座石柱、讓石柱不進遊戲。合併 origin/main（d50e9d1）為 6aa945c：tower_map 塔體檢查同時保留石柱與上游基地保留格，AGENTS.md 兩邊條目都保留，翻譯由合併後 CSV 重新匯入；合併前本機未提交的 AGENTS.md／docs/systems.md 修改先備份、還原成 HEAD，合併後以三方合併套回（無衝突），未 stash。scenes/maps/frontier.tscn 只剩繼承 tile_map.tscn，石柱機制與三種石柱模型保留；原兩座石柱配置移到 tests/levels/fixtures/frontier_mountains.tscn，terrain_mountains 改用 frontier.tres 的副本＋此地形，並驗證正式 Frontier 沒有石柱（14/14）。本輪除合併提交外未 commit／push。

- 2026-11-27 新路面與色塊明暗補齊：使用者要求新敵人套用三色塊明暗、選圖預覽與主畫面改用新版 tile、舊版丟掉。Art Slice G 敵人共用的 enemy_muted.gdshader 加入 cel_light.gdshaderinc（只改既有 shader，不新增材質組合）；石柱的 pillar_fade 本來就有 cel_light，未改。選圖預覽以 RoadSurface 產生新路面 GridMap、隱藏地形 mesh_library；主畫面 Bridge 的 58 個舊 tile 實例改為 Bridge/Tiles GridMap＋assets/models/menu/menu_bridge_library.res（RoadSurface 一次產生，全部畫成可通行路面），轉換工具用完即刪。依使用者選擇只刪沒人用的舊模型：6 個舊道路 tile 場景、wood_straight.tscn、wood／wood_light／wood_dark 材質與 build_tile_library.gd；mesh_library.tres 保留給編輯器擺格子並成為固定資產，stone.tscn（flag_ground 用）與 pillar_support.tscn（RoadSurface 用）保留，build_tile_variants.gd 只產生柱子。本輪未 commit／push。

- 2026-11-27 本次 Git 授權：使用者要求「git pull origin main」，因 18 個本機未提交檔案與遠端重疊而先停下；使用者再要求「commit」，授權在 feat/life-quality-changes 提交本聊天累積的基地遺物、3×3 石柱、散落文字翻譯盤點及相關資源／測試／文件，之後合併 origin/main（b08b532）。合併時石柱阻擋併入上游的 blocked_occupancy()／入口搜尋保留格（road_construction_search 的 protected 加入 TowerMap.obstacles），升級錯誤沿用上游 ignore_limit 並保留翻譯 key，翻譯表兩邊新增 key 都保留；上游的點擊基地開店只在非戰鬥時，集中光束只在有敵人時，不衝突。tests/levels/level_flow 的 17 項手牌收合／hover 失敗在 origin/main 原樣存在（既有）。不 push；.claude/、tests/_tmp/ 為本機檔不提交。下方「本輪未 commit／push」為授權前快照。

- 2026-11-27 基地遺物：使用者要求新增三件作用於基地的遺物，圖示為使用者提供的 assets/sprites/relics/shockbase.png／rebuild.png／focus_beam.png（白色遮罩）。RelicDefinition.base_relic=true、tower=null，併入三選一第一格通用池；卡面用自己的藍灰 accent_color (0.32,0.56,0.72)，圖示以 ui_icon_mask 上色（masked_icon()），使用情境顯示「基地」（ui.relic.usage.base）。shockbase：防線上限 −5（取得時把目前防線夾到新上限），每名敵人抵達基地時放出交叉火力式衝擊波（沿用迫擊砲落地特效），對基地 4 格內其他敵人造成 20 傷害。rebuild：波次結束且未敗北時防線 +2，不超過上限。focus_beam：只在場上有敵人時可用，此時基地上方顯示 Label3D 提示，左鍵點擊基地發射持續 1 秒遊戲時間、60 tick、每 tick 10 傷害的光束，打離基地最近的敵人；依後續要求光束視為基地到終點的一條線，目標死亡時終點以 6 tick（0.1 秒，SLEW_TICKS）從原位置快速滑到下一名最近敵人，滑動的 tick 照常消耗但不造成傷害（第一次鎖定直接貼上）；每局一次，RunRelics.spent 記錄已用，遺物列圖示變暗為 35%。依後續要求，光束發射期間基地水晶（goal 模型 CrystalCyan＋兩個 ConeCyan，共用的 emission 青色 StandardMaterial3D）變成純白且不受明暗／陰影影響：複製同一材質作 material_override，只把 albedo 與 emission 推到白色、emission 能量 1.2，使所有受光／陰影像素飽和成白，不改功能旗標、不新增材質組合；0.08 秒亮起、光束結束後 0.3 秒淡回並移除 override。執行邏輯在 scripts/relics/base_relics.gd（LevelSession 持有，加在 unit_inspection 之後以先處理點擊），LevelSession.max_base_health() 提供上限。目錄共 24 件（17 專屬、4 通用、3 基地）。回歸 tests/relics/base_relics.gd。本輪未 commit／push。

- 2026-11-27 散落文字盤點：使用者要求所有文字都用 translation 定義並有 en 與 zh_TW。翻譯表原有 key 與程式動態組出的 key（關卡標題／描述、兵種故事／情報、入口方向、卡牌速度／射程、教學標題等）都存在且兩語齊全。修正玩家可見但寫死的文字：ActDefinition.title 改存 ui.act.N（Frontier／教學資料、預設值與波次編輯器同步，時間軸以 tr() 顯示，中英皆為 ACT I～VIII，畫面不變）；升級失敗提示改用 tower.upgrade.*；F1／F2 除錯面板改用 ui.debug.*；場景中寫死中文／英文的佔位文字（卡面、塔提示、入口方向介面、結算重新開始、遺物關閉、暫停選項、時間軸 ACT、設定列）改填既有 key。共新增 25 個 key，用 4.7.2 重新匯入 .translation。開發者用的設定錯誤、編輯器／試驗場工具、語言名稱與兵種 ability_text 備援刻意不納入，詳見 assets/translations/README.md。tests/editor/text_document_check.gd 原本依賴已存在的 .godot/text-editor 資料夾，改為寫檔前自行建立。本輪未 commit／push。

- 2026-11-27 3×3 地形石柱（原「大山」）：使用者要求從雲海下探出、最高點比建築高約 2，定義為「已經擺好的塔」：不能疊塔、道路經過會被消除，展示放進 Frontier。依後續要求改為頂部比底部小的石柱：不用錐體、底面不只四方形、側面多段岩層而非單一平滑面、岩體底部約 2.0（3×3 占格內每邊留約 0.5）、頂部約 0.75～1.25 見方、頂面不平、不可有浮空石塊；捨棄柱狀節理款，以層疊款延伸三個變種，以高度、削角與裝飾區分：stone_pillar_tall（頂 3.6、少削角、頂上小岩石）、stone_pillar_grove（頂 2.7、多削角、頂上方塊樹）、stone_pillar_ruin（頂 3.1、不規則削角、頂上斷石門）；依後續要求 ruin 拿掉斷石門改為單純折面石頂，三座最上層頂面都改為苔綠色（MOSS，其餘層維持高處淺灰、低處苔綠）。tools/assets/build_stone_pillars.gd 產生，沿用 pillar_stone.tres，不新增材質；裝飾依頂面傾斜高度落地，扶壁從雲海下長上來。TerrainMountain 節點（類別名保留）由 TerrainLayout 讀取並檢查空格／重疊，LevelSession 以 TowerMap.add_obstacle() 寫進 occupied 與 obstacles，沿用塔的占格裁切／阻擋，但不是 DefenseTower（upgrade_target 用 as、remove_tower 拒絕、不在 towers）；入口擴張把 obstacles 視為保留格。Frontier 改用繼承 tile_map.tscn 的 scenes/maps/frontier.tscn（原放 tall (9,-3)、ruin (16,3)，2026-11-30 已移除、改存測試副本），tile_map.tscn 仍為共用基底不放石柱。選圖預覽取景納入地形可見模型在雲面以上的外框。level_selection 在重建網格後數秒內曾偶發失敗，之後連續四次通過。詳見 docs/systems.md。本輪未 commit／push。

- 2026-11-29 本次 Git 授權：使用者要求「git更新 並push到遠端」，授權提交目前工作樹的基地 3×3／縮小建築本體、固定小弧硬幣升級／效果文案、五秒五連點彩蛋／48 片彩帶／提供的音效、放置失敗文字／出生點附帶地塊裁切、落地封面及火把節奏，以及相關中英資源、回歸與文件。開始 HEAD=e217774、branch=experiment/routing-sandbox；fetch 後領先 origin/experiment/routing-sandbox 一筆、沒有落後。本次正常推送目前分支，連同先前 e217774 的法術／Boss 更新；不合併其他分支、不動三份 stash 或其他 worktree、不強制推送。沿用已完成的針對性 headless 結果（彩蛋 65、放置提示 43、拖放／地塊／Boss 回歸通過）；cards.tscn 兩項舊卡面斷言失敗與退出清理警告保留記錄，GPU／聽感未驗收。提交前 git diff --check 通過。下方未 commit／push 是授權前快照；.godot／引擎／成品／事故日誌保持忽略。

- 2026-11-29 彩蛋音效與放置提示：基地彩蛋改為 5 秒滑動窗內五次有效點擊，48 片彩帶以較高軌跡上升再落下、2.6 秒內清除；仍保留 2 秒冷卻且整束存活期間不堆疊。使用者 Easter_egg_sfx.mp3 原檔副本放 assets/audio/ui/easter_egg.mp3（約 1.224 秒、SHA256 相符），單一 Combat 聲道 -8 dB、不循環，結算／離場停止。CardPlacement 的點放／拖放失敗共用 PlacementNotice，在落點附近顯示真實驗證原因，約 2.6 秒淡出、不攔截輸入，成功／取消／換牌／暫停／開店／開波清除。新增主要原因的中英詞條。卡牌附帶地塊可覆蓋所有出生點：card_ground 裁除入口下方地塊及其配方端口，預覽／驗證／提交共用；入口模型與可通行性保留，塔本體及兵營駐點仍不能占入口，基地限制不變。headless 彩蛋／基地 65 checks、放置提示 43 checks、card_drag_placement 通過；cards.tscn 兩項舊卡面樣式斷言失敗（未改預期），部分行程有退出清理警告。GPU／聽感未驗收，未 commit／push。此條取代先前 1.2 秒、24 片及無音效描述。

- 2026-11-29 火把節奏放慢：道路火把的明暗及火尖擺動、防禦塔火把的明暗 Tween 速度降為 0.4，完整週期延長為原本 2.5 倍；亮度範圍、色彩、光照距離不變。未新增測試或啟動 GPU；git diff --check 通過，未 commit／push。

- 2026-11-29 升級說明與落地封面：升級選項的中英 detail 僅顯示法術效果、下波起每波張數或立即一次性取得；傷害／半徑由 BaseUpgrades.description 讀法術 Resource（神射手讀起始牌＋20）。可選時不再顯示塔種／塔數前置說明；未達門檻仍保留建造進度。Tooltip 限寬 280px 自動換行。落地缺面源於沿用靜止網格的鄰面剔除與未封底；RoadSurface 增加快取的 enclosed 版本，動畫中的石質地塊含四側與底面，鄰近靜止地塊暫時補面，最後落定恢復原剔面批次網格。保留道路頂面、橋梁形狀、導航及動畫時間，不使用雙面材質掩蓋。headless tile_animation、boss_arrival、base_upgrade_coins（62 checks）通過；新增實際三角形外向射線覆蓋測試，包含開場、相鄰錯時與 Boss 原空地網格。退出有 ObjectDB／resources 清理警告，GPU 畫面未驗收；未 commit／push。

- 2026-11-29 基地九格與硬幣升級（依使用者修正）：底座及建造占地維持 3×3，模型 Body 在三倍 Visual 下再縮至 0.8，底部對齊石台。九格保留區禁止塔／兵營駐點／特殊地塊／交通設施占用，不阻擋道路導航至原中心。取消 BasePage，硬幣改為約 46px、固定 58px 間距，由上往下排，最大僅 12px 弧度；名稱在右，hover 顯示效果。固定在基地單一投影錨點右側 100px，不再按旋轉後模型外框、縮放或視窗邊緣重新排位。只顯示里程碑已解鎖選項，選定／點空白／Esc 收合；補給箱保留商品及升級入口。5／10／15 座快照、免費每級一選及發牌時機不變。1.2 秒內五次有效基地點擊觸發 24 片結算樣式彩帶，1.4 秒清除、冷卻 2 秒；選單已開亦可連點，戰鬥可觸發但不開升級，拖曳／持牌／暫停／事件鎖優先。彩帶只用一個 Control，沿用 VictoryConfetti 繪製，結算／離場清除，不播放勝利音效。tests/cards/base_upgrade_coins.tscn 驗證小弧排、旋轉／縮放穩定與連點／冷卻／清理；未 commit／push，GPU 外觀待核對。此規格取代前版完整半圓及獨立升級頁。

- 2026-11-29 本次 Git 授權：使用者要求「git更新」，在 experiment/routing-sandbox（起始 HEAD=e9c93ff）提交本聊天累積的法術瞄準／卡牌回饋、全法術視覺與音效、音源副本及重建工具、Boss 完整路線評分／基地距離限制，以及相關資源、回歸、編輯器變更追蹤與文件。本次本機 commit，不 push／merge，不動 stash 或其他 worktree；下方未 commit 註記為實作時快照。先前已完成的 headless 法術、首領、波次、72 項平衡與真實 editor/plugin 儲存回歸通過，部分行程有退出清理警告，GPU 畫面及混音未驗收。本次提交前另通過 git diff --check；.godot／測試輸出／引擎與匯出成品維持忽略。

- 2026-11-29 Boss 選點改為完整路線評分：移除接點單格的鄰塔／威脅優先，改比較接點至基地（不含基地格）的累計 threat，再比較沿途 num_towers_around 累計；同塔跨格重複計入，代表沿途暴露而非去重塔數。每接點仍走最少格數路線，同長分岔選累計防守較強者，不搜尋繞遠最長路。WaveDefinition 的 Boss Arrival 預設出生中心直線距基地至少 6 格、含臨時接道的行走距離至少 8 格，可逐波調整。優先原三格延伸，不足時有限度延長並補齊接道，不放寬門檻。原有避阻擋／非端點／有效道路優先保留，禁止延伸段與後續路線重複折返。一般敵人排程及 3×3 空地／落地效果維持。headless 首領登場、選路、波次排程及平衡規則通過；本輪未 commit／push。

- 2026-11-29 其餘十種法術回饋：援護／齊射／狙擊分別三箭／十二箭／單支長箭，狙擊落點使用實際命中的最近敵人快照。雙區轟擊保留第一區範圍，取消清除，確認後兩區各自砲擊；延時砲擊有 0.8 秒倒數圈，原命中時才爆炸。束縛為收束鏈環、固守為青色盾徽、備戰為金色集結箭頭、援軍為雙箭頭、最後防線為盾徽與停止符號；同步卡片／瞄準配色。spell_patterns.gd 只持有數值快照、最多 24 組，共用既有 ImmediateMesh；符號是短暫施法回饋，不表示持續領域。五種支援／控制及蓄力音效離線合成，其他攻擊由使用者射擊／重砲素材變速及疊音，沿用四個 Combat 法術聲道。數值及結算時機不變。headless commander_spells 通過，GPU 畫面及混音仍待人工驗收；未 commit／push。

- 2026-11-29 重砲法術回饋：單枚砲彈斜向加速落下，0.12 秒抵達後顯示亮芯、橙色衝擊環與八片碎屑，整組 0.58 秒清除、最多八組；共用 ImmediateMesh，不新增逐彈節點。使用者提供的重砲音效裁為約 1.535 秒，落點播放一次，沿用四聲道 Combat 音效池。維持 200 傷害／1.5 格與施放當下結算，動畫不追加傷害。headless 法術回歸通過，實際 GPU 畫面及混音待人工驗收；未 commit／push。

- 2026-11-29 法術手感第一版：範圍法術可落在瞄準平面的空格與島外，完整範圍圈與敵人腳下標記共用傷害範圍查詢；援軍仍需道路，兵營強化仍需兵營。非法目標顯示紅圈與叉號，拒絕時牌面微震；施放後堆疊牌輕彈。射擊使用六支斜落箭矢及擴散圈，閃電使用上寬下窄的粗實心折線與白色內芯，援軍兩名士兵模型錯開落地。世界回饋跟隨遊戲時間，瞄準標記重用網格與節點。headless 法術回歸通過，畫面、音量與操作手感待人工驗收。

- 2026-11-25 整合 origin/main 的固定時段光源、色階著色與場景美術。Frontier 使用黃昏光源並保留基地東側入口限制。夜間 HUD 配色支援現行可收合遺物列與敵情圖示。已用 headless 驗證時段、材質資料、平衡流程、指揮官法術、首領登場與特殊事件；實際 GPU 畫面尚待核對。

- 爆破手投擲時，目標塔一旦離開場景樹或已排入刪除，立即停止顯示投擲動作，技能依既有取消規則重算冷卻。金幣按筆入帳並通知 HUD，商店關閉期間只記錄餘額與刷新價，開店時同步購買狀態。

- 首領從可達基地且防線密集的道路延伸段登場。單格接道與 3×3 空地只在該波顯示，邊角可重疊，地面震動、碎屑與首領落地同步。開場地塊由基地向外依序落下，新放置地塊亦錯開落下並輕彈；非法放塔時預覽塔身泛紅、短暫晃動。

- 基地升級頁只顯示當級已解鎖的方案。下一波入口的驚嘆號置於正菱形框中，兵種清單向上展開，各行維持相同外觀，點清單或標記均開啟下一波。

- 首次達到 5／10／15 座實體塔時，各自記錄當下塔種，鎖定該級可選升級。準備期點基地直接進入獨立升級頁，補給箱也有入口。手牌扇形外側傾角為 4°，弧高 8px。

- 手牌使用弧形扇排、動態間距、選牌避讓與逐張展開。相同法術與數值共用牌堆，左上角顯示數量，右下角顯示快捷鍵。戰鬥中閒置收合，點空白可收牌，移回或點擊牌堆展開；拿牌瞄準時保留展開。點放與拖放共用放置／施法判定，拖曳牌面與命中區分開。此規格取代早期手牌平行同高的配置。

- 指揮官法術與基地升級：射擊每波一張，半徑 1 格、70 傷害。準備期從基地／補給箱按場上實體塔數 5／10／15 免費選一次該級升級，依塔種組合開放選項。Lv.2／3 從下波發牌，Lv.4 立即給一張一次性決戰法術。已發的牌保留原數值。前線兵站及快速應變各每波增加一張援軍，每張召喚兩名臨時士兵。齊射對空地皆造成 140 傷害。法術資源在 assets/data/spells/，回歸入口 tests/cards/commander_spells.tscn。

- 2026-11-24 Event UI Art Slice A：特殊事件使用置中的暖白桌遊牌視窗及淡遮罩，單卡含共用 SVG 圖集插畫、名稱、原效果、資料驅動的代價／收益及停用原因。視覺容器可排三卡，現有九事件仍二選一；短視窗可捲動。固定按鈕命中區，卡面以實際時間錯開進場、hover、按壓和離場。事件仍由原管理器即時驗證與結算，需要選塔時沿用高亮與點選。詳見 docs/special_events.md 與 tests/events/README.md。

- 2026-11-20 視覺更新：防禦塔成功升級時，塔身短暫發光並向上散出金色粒子。敵人效果與塔癱瘓以透明無框符號輕微浮動。下一波入口常駐字形「!」，維持固定 40×44 命中區與滑入清單。

- 2026-11-20 Enemy Art Slice A 第二輪：九種普通敵人使用 `assets/models/enemies/slice_a/` 的 Blender GLB 與 GPU 動作。獵犬沿用 `quickfeet`；鼠群每員顯示一隻，五員各自有生命與選取並共享路線；血法師成功治療後駐足 0.55 秒，爆破手投擲時沿用既有前搖駐足，結束接回原路點；飛行高度仍由既有 waypoints 加入。戰鬥姿勢與拾取共用離線剛體動畫，每個實例以 enemy_id 錯相並跟隨遊戲時鐘。原始檔、尺寸與重建見 `tools/assets/blender/enemy_slice_a/model-spec.md`，同場檢視見 `tests/enemies/enemy_art_gallery.tscn`。

- 2026-11-19 底部部署UI／商店入口：只改手牌與商店入口，不重排上方基本HUD／時間軸／倍速暫停。手牌改平行同高、淡米白SVG細框／輕角飾、低飽和分類，選中才加強框線且搖動縮至±0.15°；三條右側書籤仍顯示傷害／攻速／描述，紙色及陰影柔化。關閉商店時Root商品區完全隱藏，原右下常駐牌堆取消；ShopView/Entry為32px補給箱按鈕，正式HUD放在既有操作群之後，倍速／暫停位置不變，工具場景右上。按鈕反覆開關／基地點擊共用Shop原有交易及階段守衛；基地拾取沿用UnitPick模型射線，相機拖曳、持牌、單位檢視、暫停／開波／事件鎖優先。教學焦點同步改為補給箱；正式關卡Esc在開店時先收回商店。四商品／價格／刷新／金幣／放置核心及商店卡面保留。本輪不commit／push；開始HEAD=bc668e8，原有project.godot畫質調整保留。

- 2026-11-19 本次 Git 授權：使用者要求「git更新並推送到遠端」，授權提交本聊天累積的敵人無血條／死亡資訊快照、驚嘆號與Hover兵種清單、未讀Badge／遺物收合、玩家直接放置入口／上次區域排除、共用建路／新舊路口銜接、第二關禁止基地東側入口，以及相關雙語資源、測試與文件；正常推送 origin/experiment/routing-sandbox，包含先前尚未推送的 Special Events 提交及既有 main／Art Slice G 整合歷史。開始HEAD=1f097a6，fetch後本分支領先追蹤分支5筆、沒有落後，本次不再合併其他分支、不操作其他worktree、不強制推送、不動三份stash。下方未commit／push為授權前實作快照，build／bin／.godot／匯出與日誌維持忽略。

- 2026-11-19 道路銜接／第二關東側修正：生成道路的接口限制改為可由玩家後續施工開啟，普通塔牌、事件道路卡與地塊建造共用 ConstructionLayout 的雙向接點處理；不讓未施工的相鄰平行路自動合流、不繞過手動配方的封口或塔／特殊地塊障礙。port_overrides 的低四位仍是出口，bit4僅標記生成道路來源，不傳入 native 道路遮罩。LevelDefinition 新增 Expansion Blocked Goal Sides；第二關 frontier 只勾 East（2），基地以東半平面含東北／東南角落不提供入口候選，提交亦驗證。其他關卡預設0；保持玩家直接選落點、上次區域排除及原分流。本輪不 commit／push。

- 2026-11-19 使用者修正入口放置：新入口必須由玩家自由選擇地圖候選格，系統不得自動選區或落點；只移除先選北／西／南等方向的步驟。一次顯示全部允許區域，Hover 預覽入口與自動建路，點擊才提交並記錄方位。上次放南方，下一次南方整區候選不提供；只排除上一次，較早區域會重新允許。沒有替代區域時仍沿用原防卡死回退。此修正取代11月18日自動落點實作與測試；其餘UI、獨立建路及Level／ACT時機保留。

- 2026-11-18 UI/UX 與入口擴張：基於 HEAD=1f097a6，四項優化已接入正式關卡；本輪不 commit／push，不動 stash／其他 worktree。敵人頭頂不再提交生命值條，保留護盾／技能／效果；選中敵人死亡時解除 Node 參照並保留純數值快照、0 HP 與「已擊殺」，切換或空白取消。入口擴張仍依 Level／ACT 原時機，但取消方位按鈕，玩家直接在全部允許區域的候選格中自由點選落點；按目前地圖邊界分類四區，只排除上次成功擴張的區域，沒有替代才同區回退。共用 RoadConstructionSearch 決定幾何，供擴張與偵查兵事件使用，優先獨立通基地附近、受路長上限約束，必要才提早合流；經原 ConstructionLayout 驗證提交，未修改 native 導航／分流。每入口改為固定點擊區的鐘擺驚嘆號，Hover 顯示最終排程名稱×數量直列；情報單一圖示左上未讀 Badge，只讀真正顯示的敵人條目；遺物列可收合成圖示＋總件數，窄視窗於下方展開。此段取代舊的方位按鈕、常駐開波文字／兵種圖示、死亡即取消及遺物不可收合描述；完整規則／參數／驗證見 docs/ui_ux_expansion.md 與 docs/HANDOFF.md。

- 2026-11-18 本次 Git 授權：使用者要求「更新git」，授權提交本聊天的 Special Events V1、九事件／五種特殊卡、時間軸圖示、中英文本、相關測試與文件；本次不 push。開始 HEAD=852bd5b、branch=experiment/routing-sandbox，工作目錄乾淨，已存在先前完成的 origin/main 快進。上述事件變更位於當日合併前的最新 stash 3ca45e0，本次以 apply 恢復，沒有衝突；三份 stash 全數保留，不操作其他 worktree、不再合併其他分支。恢復後 Windows Godot 4.7.2 事件回歸284 checks／failures=[]，import exit0；保留既有退出清理警告。先前未commit註記為實作快照，本次依授權提交；build／bin／.godot／匯出與日誌仍不提交。

- 2026-11-17 Special Events V1：正式 LevelSession 每完成五波、且還有下一波時抽一次九事件二選一；15 波於 5／10 觸發、15 直接勝利。順序為在途攻擊收尾→ACT 遺物→新增入口→特殊事件→準備，過程共用鎖並防連點。事件及五張特殊牌資料在 assets/data/events/，Level 可指定 catalog；event.* 中英文本納入遊戲文本編輯器。沿用 BuildCard／手牌／TowerMap 驗證、預覽、旋轉、動畫及音效，特殊牌不進商店；特殊地塊占格獨立但與塔合併阻路。藥劑只於該次升級忽略上限；徵兵停火下一波、波後恢復。增援只加入下一波 WaveDefinition 複本、每入口分別追加 fixed_start 群組，仍由原排程／分流處理；原路線算法未改。新路先搜尋驗證相對獨立支線，再用原 ConstructionLayout 提交。寶石／碎石按同批卡牌實際放置達標，集中刷新塔與友軍真實傷害，小寶石走正常清波 reward。未指定的增援預設鼠群12、飛翼獸6、重裝兵5，皆從入口1、可編輯。說明與所有預設見 docs/special_events.md；人工入口 tests/events/playground.tscn。本輪不 commit／push。

- 2026-11-24 本次 Git 授權：使用者要求「commit」，指定從 main（852bd5b）開新分支 feat/life-quality-changes 提交本聊天累積的時段光源／雲色／環境光／夜晚淡色 HUD、遠方島嶼閃爍修正、色塊式明暗、路面石英色與橋頭、塔模型接縫、弩砲弓弦及相關資源／測試／文件；未追蹤的 scenes/maps/splitline.tscn 依使用者要求捨棄。不 push；.claude/、tests/_tmp/ 為本機檔不提交。下方「本輪未 commit／push」為授權前快照。

- 2026-11-24 時段雲色與環境光（天氣效果第二步）：TimeOfDayPreset 增加 background_color／ambient_color／ambient_energy 與 cloud_low／cloud_high，沿用 Art Slice G 的 project shader globals cloud_low／cloud_high（雲海、柱底、遠方島嶼霧化共用 cloud_color），不改 shader、不新增材質組合。LevelSession 以 TimeOfDayPreset.claim() 套用並複製 Environment（不改寫共用 level_environment.tres），_exit_tree 以 release() 還原雲色為 Project Settings 預設，只有最後 claim 的關卡可還原；主選單與選圖預覽維持預設。DisplayWarmup 改用 environment_key()，忽略 background_color／ambient_light_color／ambient_light_energy。noon 必須等於 project 預設與 level_environment.tres。頂列 HUD 對比：使用者要求移除頂列白色漸層，改為黑夜時把文字換成淡色；TimeOfDayPreset.hud_light_text（只有 night 為 true）時 LevelSession 呼叫 HudTextPalette.apply_light()，只加顏色覆寫（時間軸 set_palette、金幣、防線、倍速／暫停圖示、Boss、遺物數量 count_color、新敵人通知），防線 integrity.svg 用大於 1 的圖示倍率；不加底色、不換主題，暫停選單／手牌／對話框維持原配色。dusk 配色依使用者要求改為橙紅為主（雲 (0.86,0.46,0.34)→(1,0.78,0.56)、光 (1,0.55,0.32)、環境光 (0.78,0.52,0.42)），不帶紫色。morning 依使用者要求改為杏色帶一點藍（雲隙淡藍 (0.74,0.76,0.88)→雲頂杏色 (1,0.9,0.8)、光 (1,0.86,0.72)、環境光 (0.68,0.7,0.82)）。level_teardown 的「Normal completion lost or duplicated its reward」在改動前的 main 同樣失敗（既有）。詳見 docs/systems.md「時段光源與雲色」。本輪未 commit／push。

- 2026-11-24 時段光源（天氣效果第一步）：使用者選擇「關卡固定時段、立即切換、加上光色」。LevelDefinition.time_of_day 引用 assets/data/rendering/time_of_day/ 的 morning／noon／dusk／night（TimeOfDayPreset），LevelSession 改關卡 Sun 的顏色、強度與 rotation_degrees；陰影設定、主選單與選圖預覽不變，不新增 shader 變體或預熱組合（Environment 與雲色見下一步的時段雲色條目）。空白等於 main.tscn 原 Sun（noon.tres 相同）。dusk／morning 仰角依使用者要求分別由 -18°／-25° 提高到 -40°：色塊明暗的全亮門檻 NdotL>0.6 對平地約等於仰角 37°，低於此地面只到中階。依使用者要求指定 tutorial=morning、frontier=dusk、bridge=night（bridge 地形 Start2 不在道路上，目前無法載入）。詳見 docs/systems.md「時段光源」。本輪未 commit／push。

- 2026-11-24 路面石英色（取代同日「路面磚縫」）：依使用者要求移除路面地磚，road_surface.gd 不再產生 flagstone（刪除 _cobbles 與 SLAB_* 常數），路面為單一平整淺石英灰 ROAD=d6d7d3，只用頂點色＋既有 solid_color 材質、不加貼圖／shader／高光（正交鏡頭下平面高光會整片同時亮暗）；不可通行的灰化路面 INACTIVE 改為 a3a8a7（原灰石板的平均亮度），路肩斜面改為每 quad 一個平色的硬邊色塊；路面上靠路肩的接觸暗帶依使用者要求移除（bank_contact 回歸改驗證路肩旁無暗帶）。路面再抬高：ROAD_HEIGHT 0→0.025、BANK_SLOPE 0.045→0.028，路肩頂 0.065 不變，地基 GROUND_HEIGHT 同為 0.025。road_refinement depth_flow／bank_contact --verify、combat/tower_integration 通過。本輪未 commit／push。

- 2026-11-24 橋頭修正：依使用者指出的三項（高度沒接平、橋頭露縫、路端綠色草條），road_surface.gd 橋頭楔形改為「路面底→斜邊升到地磚頂→近水平接橋面 0.051」，補兩側與背面側壁（深 0.06）封住路肩轉角的天空縫；路面盡頭的島緣唇邊改用路面底色。新增 `_face()` 依外向量自動決定繞向。depth_flow／bank_contact 通過。本輪未 commit／push。

- 2026-11-24 弩砲弓弦動畫：弓弦交叉／超出 nock 的原因是 BowString 靜止姿勢帶旋轉又有不等比縮放，混合器把縮放軌道套到錯軸。towers.py 新增 StringAim±1 父節點承接位置／旋轉，BowString 只播縮放；build_art_slice_g.gd 同步改軌道。只重寫 ballista.glb、ballista_art.tscn 與重建網格，其他塔 tscn 的 unique_id 雜訊已還原；72 格弦端誤差 1.5e-7，tower_integration 通過。本輪未 commit／push。

- 2026-11-24 路面地磚：依使用者要求在石英灰路面上鋪低矮斜邊地磚，road_surface.gd 的 `_pavers` 依格座標挑固定種子產生的 16 種隨機版型（0.5×1／0.5×0.5／0.25×0.5 與錯縫 0.25＋0.5＋0.25，無十字縫、相鄰格不重複，對齊地圖格線、被路肩裁切），底退 0.025、頂退 0.05（0.5 磚為底 0.45／頂 0.4，頂面間距 0.1），高 0.015，亮度 ±3%；磚縫露出的路面底色暗 2%（FLOOR_DARKEN）。敵人 GROUND_OFFSET 0.025→0.04、兵營友軍站位同步加偏移，塔偏移不變。bank_contact 依實際版型找同一塊磚頂面取樣。depth_flow／bank_contact／route_batch／tower_integration 通過；combat.tscn 的 4 個塔節點錯誤在 HEAD 同樣存在（既有）。本輪未 commit／push。

- 2026-11-24 塔模型接縫：使用者要求修正 Art Slice G 塔的牆磚與八角牆頂接縫。style.py 的 wall_ring／wall_rect 改為連續斜接牆殼＋方正淺嵌石磚（取代隨機旋轉的獨立浮磚），迫擊砲／十字火力牆頂改為單一 ring_prism 八角環；牆磚亂數消耗不變，其他零件與 broadside 位元組相同。遊戲 GLB 用 gltf_writer.py 重寫，build_art_slice_g.gd 重建 integrated part .res，*_art.tscn 只有 unique_id 雜訊已還原。前後特寫在 .godot/test-results/modeling/art_slice_g_seams/。詳見 docs/systems.md「Art Slice G 塔模型的牆面與牆頂」。本輪未 commit／push。

- 2026-11-24 色塊式明暗：依使用者選擇，全部世界物件（solid_color 道路／木橋／塔／端點／敵人、柱底 pillar_fade、遠方島嶼 distant_island）共用 assets/shaders/cel_light.gdshaderinc 的 light()，把 NdotL 量化為三階（>0.6 全亮、>0.2 中階 0.5、其餘暗），方向光投影陰影另以 ATTENUATION<0.7 硬邊判定、只壓到中階（不可再把 NdotL×ATTENUATION 一起門檻化，shadow acne 會在側面畫出鋸齒磚紋）；環境光、emission 與雲影不量化，高光改硬邊且只在 ROUGHNESS<1。只改既有 shader 內容，不新增材質組合或 program；調階數改 include 常數。solid_material 回歸改用 tests/enemies/cel_reference.gdshader 為像素參考並加三階球體檢查。tests/menus/startup_loading.gd 的三項 Level 重用失敗與 tests/tower_visuals/input.tscn 的「Base group starts actual wave and locks editing」在移除本修改後同樣出現，屬既有問題。詳見 docs/systems.md「色塊式明暗」。本輪未 commit／push。

- 2026-11-24 遠方島嶼閃爍修正：build_distant_islands 的 face() 翻轉法線時一併反轉繞向（原本約 7～8 成三角形內外顛倒），並讓草地／土層／岩石／石柱／樹幹以 SINK=0.02 互相嵌入、不共用平面，已用 4.7.2 重建 distant_island_0～2.res。只改網格，不改擺放、材質、shader 或數量；詳見 docs/systems.md「外觀變種與雲海」。本輪未 commit／push。

- 2026-11-09 本次 Git 授權：使用者要求「git更新 並推送到遠端」，授權提交本聊天自 d0704ad 後累積的五事件時間軸／每五波新增入口、卡片便利貼／射程呈現、遺物與敵人文本／集中編輯器、Inspector塔價、遺物池與熟客優惠、選圖施工提示／橋梁阻擋、Web匯出排除與音訊接線修正、相關資源／測試／文件，包含工作目錄內使用者手動調整的關卡／塔價／主題／教學與橋梁地形。fetch後本分支與origin/experiment/routing-sandbox同步；origin/main另有更新，本次不合併。下方未commit／push均為授權前實作快照；正常推送目前分支，不動兩份舊stash、不改其他worktree、不強制推送。build／bin／.godot／SDK與匯出ZIP維持忽略，不提交。

- 2026-11-09 Web 無聲修正：Chrome 正常手勢解鎖後 AudioContext 已 running，但原 Web Sample 匯流排為 0→1→2→0 的閉環，實際輸出為0。GameAudio 建立 BGM／Combat 改用 bus_count 增長，避開 Godot Web add_bus(-1) 排列錯誤；不改音量、淡化、原音檔、單執行緒或 Sample 低延遲模式。修正後 Chrome 實測 sends=[null,0,0]，BGM、隔離後UI音效、BGM／Master靜音與恢復的實際輸出均通過；首次點擊前依Chrome政策保持suspended。新增tools/web/verify_release_audio.cjs，仍排除於遊戲PCK之外；已重新匯出有聲修正版，本輪未commit／push。

- 2026-11-09 Web 交付：使用者要求匯出可在 Chrome 執行的遊戲並排除測試／編輯工具。正式 preset 擴充排除 addons、製作來源與非必要獨立場景；保留 main 共用基底及正式卡牌使用的 catalog 類別，不整個排除 tower_tile_editor。Web 原生模組以 Emscripten 4.0.20／threads=no／template_release 在 .godot/web-native 隔離建置，未改 Windows 的 godot-cpp/gen 或 DLL。輸出 build/web，附純系統 PowerShell 的 StartGame.cmd／StartGame.ps1 本機 Chrome 啟動器；成品與 SDK 留忽略目錄。本輪未 commit／push。

- 2026-11-09 選圖施工提示：本局設定在左側「額外事件／啟用」右側同一行顯示施工提示，保留右側起始手牌原有提示文字，依輕鬆／標準／挑戰分別顯示使用者指定的三句施工表情文本，只顯示一句；不改原排版或實際難度規則。橋梁在地圖說明下方既有留白顯示「關卡還未完成 因為我期中考炸了( ºΔº )」，未解鎖時仍沿用原有鎖定；解鎖後點下一步停在原頁，只讓「未完成」變紅並水平搖晃、復原，連點重播，不進本局設定或啟動。新增中英文詞條仍由遊戲文本編輯器統合修改。本輪未 commit／push。

- 2026-11-09 遺物池／熟客優惠：三槽為通用、場上塔種弱關聯專屬、任意專屬；第二／三槽不得以通用補位，專屬不足就減少選項。熟客優惠改為每局最多一次，取得後每成功付費刷新 3 次，下一次免費，免費後循環重計且跨波次保留；失敗刷新不計次。CardShop 保存計次，基礎 reroll_price 不變，current_reroll_price 提供實付價格與零金幣免費刷新。中英文描述同步更新；本輪未 commit／push。

- 2026-11-09 防禦塔售價 Inspector：TowerDefinition 的 card_price 移至最前面的「商店」分組，保留原欄位與 .tres 儲存格式，可在屬性檢視器直接修改 Card Price。整數且最低0，變更發出 changed；新抽出的 BuildCard 仍讀此金額，同種塔不同地塊共用售價。開 assets/data/towers/ 的塔資源、修改後儲存並重新執行；tower_tiles 配方不是售價來源。沒有改動現有六塔金額，文本編輯器仍只管理文案。未 commit／push。


- 2026-11-08 遊戲文本編輯器：新增已啟用的 addons/text_editor 主工作區（Godot頂部「遊戲文本」，或專案→工具→遊戲文本編輯器），提供分類／全文搜尋、中英多行編輯、原生Undo／Redo、遺物實值預覽、未儲存追蹤與重新載入確認。所有現有翻譯表與新增集中玩家文案共用CSV；把敵人故事／路線／能力、時間軸／單位資訊／結算等散落的中英字串接到GameText，保留本輪起始使用者已自行改過的敵人文案。舊兵種Resource文字僅作新增未建詞條兵種的備援，正式單位檢視也讀集中詞條。儲存僅改CSV文字欄，不改ID或任何數值Resource；保護花括號與printf參數，保留未改列、多行／引號／BOM／換行格式，外部變更時拒絕覆寫。遊戲runtime不引用editor外掛；語言代碼等程式設定不是可編輯文本。使用方法見 addons/text_editor/README.md。本輪不 commit／push，不覆蓋既有資源數值或主題修改。


- 2026-11-08 遺物／敵人進度文案：21 件遺物中英描述改為完整數值、作用對象、條件、副作用與重複上限；由 RelicDefinition.localized_description() 將翻譯模板的 placeholders 讀取 Resource.parameters／塔成長／部署資料後格式化，三選一、進度頁、持有詳情／tooltip 與試驗場共用，禁止直接把未格式化的 description_key 文本送到 UI。倍率區分傷害倍數、攻擊間隔與攻速；冰霜顯示單次實際減速約15.55%、疊加漸近60%，集中右舷為2.5倍／+150%，爆炸砲彈波及的是友方防禦塔（含自身）。遺物卡232×400、描述14px（必要時至12px）、段間空行與行距3px，Debug重抽依實際卡片底緣定位；切語言只更新文字，保留卡片／焦點／選取狀態。敵人進度說明包含完整行進路線行為與開波後不換路：快行兵避火力、重裝兵迎火力、盾衛／血法師跟隨主力道路、爆破手接近塔群、偵查兵只走最新完整道路、飛翼獸沿最短道路飛行、鼠群同群共路，士兵／首領多路分流；不顯示搜尋演算法／權重／配額。特殊能力描述直接讀資源的距離、時間、數量。僅文字與排版，未改數值或尋路／戰鬥／獎勵規則；本輪未 commit／push。


- 2026-11-08 卡片資訊便利貼（最新）：手牌與展開商店 hover 防禦塔卡時，共用三張橫長便利貼，一般貼住卡牌右緣並以 0.18 實際秒依序向右展開；商店最右側尚未售出的防禦塔卡改貼左緣、向左展開，三貼右端對齊卡面左緣，避免遮住自身卡面，跟隨卡牌 Visuals 的扇形／搖動角度。前兩張為傷害、攻速（152／170px ×至少30px），描述貼較大（260px ×至少60px）；僅顯示這三項，移除塔名、射程、基礎數值標題。右緣不足時整組向內收、仍與卡牌重疊貼合，限制於 viewport，不攔截點擊／拖牌。傷害由 default_damage×attack.damage_multiplier 四捨五入，兵營改讀每名士兵 deployment.damage／interval。攻速間隔 ≤0.6 秒快、≤1.2 中速、≤2 慢，其餘極慢，僅分級、不改數值。文案沿用 card_names.csv 的 tower.<id>.description，哨塔為「射出箭矢，對單一敵人造成傷害」。迫擊砲為「發射砲彈，對地面敵人造成範圍傷害」；十字火力移除波次旋轉文案；空舷艇砲為「側舷開火，對兩側敵人造成傷害」。六塔中英描述依完整語意提前換行；過長單行由原14／15px 降至最小12px，避免裁字，不改全域字體。買不起的未售商店卡也可查看；收店、收牌、拖牌、暫停、選入口／開波／戰鬥、離窗或失焦清除。射程依使用者確認僅統一顯示風格，保留真實格域／圓形／砲口膠囊與兵營道路裁切；放置預覽與單位檢視共用 RangeAppearance 的綠色半透明色面／外輪廓／線寬，不改戰鬥、道路或經濟規則。本輪未 commit／push。


- 2026-11-08 時間軸最新規格：保留 ACT 名稱與五 ACT／十五波結構；固定 360px、五事件視窗，事件可為波次／遺物／新入口。黑點固定第二格，左一個過去事件、當前事件、右三個後續事件；開場左格留空。ACT 垂直分隔線位於上一 ACT 的遺物／入口之後、下一 ACT 第一波之前，不佔事件格。波次使用圓點、遺物與入口直接使用獨立圖示（不附加波次圓點），下方加簡短名稱；既有 1 秒開波進度驅動事件整列往左滑移，黑點最多放大 16% 後回復，不再顯示向右累積的進度填色。遺物與入口使用 0.35 實際秒滑移；暫停凍結動畫。上方顯示目前事件所屬 ACT，遺物／入口仍為獨立事件。時間軸置於畫面中央，兩側 HUD 向外配置，取得遺物不移動黑點。結尾僅顯示剩餘事件，不補假事件。此規格取代之前常駐展開全部波次的時間軸。


- 2026-11-08 最新 Merge 整合：依使用者確認採用 main 常駐展開時間線、整合進度頁、道路流量／年代尋路與 EnemyAbility 規則；保留 Sandbox 音訊、教學引導與結算慶祝、擊殺金幣、單位檢視。單位檢視改接敵人實例快照與舷炮砲口膠囊射程。普通勝利新增直接下一關／返回主選單，教學繼續仍進選圖頁。舊音訊文字以程式目前值為準：click=0.11、hover/card_hover=0.1375，保持合併前設定。舊緊湊時間線與獨立圖鑑規格已被 main 最新介面取代。

- 2026-11-08 Merge 授權：完成目前 bf3ed4b 與 d52329e 的既有 Merge，再整合 fetch 後最新 origin/main e1100ed。使用者確認採用 main 最新介面與規則，保留 Sandbox 音效／教學／單位檢視及擊殺金幣回饋；不 push，不動兩份舊 stash。初始 index 與工作目錄與重建合併樹完全一致，沒有額外未提交修改。

- 2026-11-08 本次 Git 授權：使用者要求「git更新並push到遠端」，授權提交 f0284da 之後本聊天累積的擊殺 1 金幣／旋轉硬幣／HUD 與音效、點擊與勝利音量、單位選取／即時資訊／範圍、緊湊膠囊排版與舊 hover 修正，以及相關素材、測試和文件，正常推送 origin/experiment/routing-sandbox。fetch 後本分支與追蹤分支同步；下方本輪未 commit／push 為實作快照。本次不合併其他分支、不操作其他 worktree、不強制推送、不動 stash；.godot/ 日誌與截圖不提交。

- 2026-11-08 單位檢視：正式 LevelSession 加入單一 UnitInspection，左鍵點塔／敵人切換即時資訊；空白取消，有選取時 Esc 先取消，沒有選取才沿用暫停。點擊經既有鏡頭 click／drag 仲裁及 GUI 後才拾取，不增加 PhysicsBody；以模型各 Mesh 的局部 AABB 與正確 world transform 求最近射線交點，GPU 敵人沿用實際 pose／避讓／匯入 transform。建造持牌／拖牌、開店、入口／遺物／載入／轉場及教學引導至 PRACTICE 前停用選取，戰鬥中可檢視且不暫停。共用底部緊湊半透明膠囊面板（540px、17px 標題，敵人標籤併標題，移除重複類型／格域／關閉列）讀實例數值、攻擊倍率、士兵設定、敵人波次快照與即時 HP／護盾，僅資料變動更新文字。範圍沿用 attack_offsets 或 Volley 的 combat_origin／連續半徑，包含方向、完整塔體、巡邏與右側限定；兵營依實際駐點／接戰半徑及 path 可達道路裁切，有遠程遺物時另標士兵當下射程。只重建選取範圍，死亡／抵達／移除／結算／離場清除，暫停隱藏而保留選取。準備期面板優先在手牌右側保留低位、空間不足才上移，戰鬥回底部中央；正式關卡停用舊 TowerHover 泡泡，範圍改明顯綠色；0.18 實際秒淡入淡出。未更改戰鬥、道路或經濟規則，此輪未 commit／push。

- 2026-11-08 擊殺金幣回饋：使用者確認每隻有效擊殺新增 1 金幣，保留原清波／遺物獎勵；正式 LevelSession 透過 Shop.grant_gold 入帳，再以 gold_granted 通知純呈現層。最多重用 6 個固定 UI 尺寸 Popup，0.25 實際秒／70 螢幕像素內合併；使用單枚 16px 金色圓形硬幣、不顯示數字，上升時繞中央垂直直徑翻轉一圈；合併仍只脈動、不重設 0.6 秒生命，上浮 20px，超限無鄰近候選即略過視覺，不漏收益。死亡錨點包含視覺避讓偏移，持續隨鏡頭投影、限制畫面邊界。HUD 輕微縮放以 0.25 秒限頻；gain_gold.mp3 原檔副本走 Combat、增益 0.35、單聲道且至少間隔 0.25 秒／前次播完才再播。暫停凍結生命／音效但保留投影，結算／離場清除。此輪未 commit／push。

- 2026-11-08 本次 Git 授權：使用者要求「git更新 並 push到遠端」，授權提交本輪教學流程／延後發牌／精確焦點框、輕量教學與結算介面、中英換行、勝利音效與向外碎紙動畫，以及相關素材、測試與文件，正常推送 origin/experiment/routing-sandbox。開始 HEAD 4a61359，fetch 後與追蹤分支同步；下方本輪未 commit／push 為實作時快照。本次不合併其他分支、不操作其他 worktree、不強制推送、不動 stash；臨時音訊探測與截圖／日誌留 .godot/，不納入提交。

- 2026-11-08 教學比例／勝利慶祝：教學標註 Panel 整體縮至 0.9 倍，保留原行距、換行與操作。勝利結算左右各 12 片、共 24 片低彩度 UI 碎紙／細帶／菱形／三角，延遲 0.08／0.13 秒各一次向外上方噴發（碎片尺寸不變，水平速度 100–210 px/s、阻尼 0.9，增加距離與散度），阻尼、下落、旋轉並在 1.4 實際秒內清除；不出現實體砲具、不遮擋中央內容，不循環、失敗不播。勝利同時一次播放 assets/audio/music/victory.mp3（使用者提供原檔副本、約 3.918 秒），先快速淡出 BGM，音效自然 finished 後才淡入平時 BGM；使用 BGM bus、基礎增益 0.8，重玩／離場會取消 pending 接歌並淡掉音效。同一結算不重播慶祝，動畫不鎖操作。本輪未 commit／push。

- 2026-11-08 教學／結算視覺：教學改為單側 1px 線與向右淡出的低對比半透明資訊標註，沒有完整外框或圓角；步驟為 01 / 05 的 Medium 小標，另有 Light 操作標題、原有說明及低調快捷鍵／進度層級，保留原文字與操作條件。結算移除米色卡片與完整矩形邊框，以中央主選單菱形徽記、細線、36px 勝敗主標與三欄統計排版，教學完成文字及重玩／繼續都屬同一組中央內容；背景為柔和徑向白罩，所有按鈕共用透明文字與焦點底線。勝利主標「守住了這條路」，教學通關作小標；失敗保留暖灰紅標題／菱形。0.2 秒教學淡入、約 0.4 秒結算序列淡入使用實際時間，不鎖操作。本輪未 commit／push。

- 2026-11-08 教學體驗：1/5 只練鏡頭、沒有手牌；進入 2/5 才依序發三張卡至左下角。指定放置與升級 hologram 為青色半透明、以實際時間平滑閃爍；需要選牌／自行點開商店／購買／刷新／開波時，以收斂至目標邊界附近的框線與挖孔暗罩提示，框線收縮後微幅脈動，操作完成淡出，遮罩不攔截輸入。4/5 及刷新步驟均不自動開店。第三波收尾直接通關，不選遺物、不再顯示教學對話框；原完成文字移至勝利結算，中央結算內容中提供重新開始與繼續下一關，繼續透過一次性選圖 ID 交接至第二關選擇戰場頁。普通關卡遺物流程保持原規則。本輪未 commit／push。

- 2026-11-08 最新 Git 授權：使用者要求「git更新並push到遠端」，授權提交本輪完整塔體中心旋轉、異種塔重疊預覽／升級過濾、相關測試與文件，並正常推送 origin/experiment/routing-sandbox，包含先前本機音訊提交 6163ba8。開始 HEAD 6163ba8；fetch 後本分支領先追蹤分支 1 筆、沒有落後。origin/main 有更新但本次不合併。下方未 commit／push 為本次授權前快照；不操作其他 worktree、不 merge／rebase／reset／clean、不強制推送、不動 stash。

- 2026-11-08 異種塔重疊：只有所持卡牌的 TowerDefinition 與既有塔相同，才採用升級預覽／升級命中補償／權威升級。不同塔種繼續顯示所持塔牌的模型、地塊與射程，使用一般重疊驗證並標紅；放置失敗保留卡片、原塔等級與地圖。同種塔即使已滿級，仍沿用既有升級錯誤顯示。本輪與前項旋轉修改一併維持未 commit／push。

- 2026-11-08 放置旋轉：正式選牌／拖牌的 R 與單擊右鍵，改繞完整塔體占格包圍框中心轉向，道路跟隨同組補償；迫擊砲／交叉火力等 2×2 正方塔四方向維持同一組占格。以選牌起始朝向作絕對基準，不逐次累加位移；長寬奇偶不同的矩形在半格差異時取最近整格，轉滿一圈回原位。BuildCard 的資料座標、place_selected 等原點 API 及教學 hologram 仍使用配方原點，由 CardPlacement.pick_card_cell 統一把游標轉成補償後的原點供預覽／點放／拖放；升級優先命中游標下的同種既有塔。單格塔與交通設施行為保留，獨立批次試驗場的既有預擺項目旋轉未改。本輪未 commit／push。

- 2026-11-07 最新 Git 授權：使用者要求「git更新」，授權提交本輪 OGG BGM／號角與淡化、三類音量設定、點擊／hover／放置音效、非法放置紅格回饋、哨塔合成射擊音效，以及相關測試、重建工具與文件；本次不 push。開始 branch 為 experiment/routing-sandbox、HEAD e5088df，現有差異均為本次聊天累積成果。下列音訊階段的未 commit／push 為本次授權前快照；不操作其他 worktree、不 merge／rebase／reset／clean、不動 stash。

- 2026-11-07 哨塔攻擊音效：assets/audio/towers/sentry_shot.wav 為本專案程序合成的 0.22 秒弓弦彈放／箭矢破風聲，來源工具 tools/assets/build_sentry_shot.gd；integrated/sentry.tscn 指定匯出 shot_sound，沿用真實 fire_event 與 Combat 六聲道射擊池，不在預覽播放、不改攻擊數值。實際 tower_integration 84 次配置／旋轉與開火音效接線驗證通過；未 commit／push。

- 2026-11-07 音訊：使用本專案 assets/audio/music/ 內的平時／戰鬥 OGG 與開波號角 WAV（BGM 使用 Downloads 指定新版，號角來自先前指定原型路徑；各為本專案副本，不建立執行依賴）。GameAudio Autoload 跨場景播放平時 BGM，正式關卡開波等待開始時淡出平時音樂、播一次號角後淡入戰鬥 BGM；波次及在途攻擊收尾後、勝敗、重玩或離場淡回平時，不播結束號角。全部 BGM 的播放基礎增益為 50%，滑桿預設維持 50%，號角基礎增益 50%；一般開始／切換 1.5 實際秒淡化，戰鬥結束／離場回平時延長至 4 秒，皆用 smoothstep 平滑包絡，循環尾端提前 2 秒交叉接回開頭；不受倍速或暫停影響。共用音效設定保留靜音，增加整體／BGM／戰鬥音效 0–100% 滑桿，號角、射擊與放置音效走 Combat bus，所有 BaseButton 的 pressed 播 click（走 Master，CLICK_GAIN=0.55）；placement／wrong_placement 分別在權威放置成功／拒絕時播放，非法放置讓原紅色格面短亮並於 0.4 實際秒復原，不改導航或消耗卡牌。新音效副本位於 assets/audio/ui/ 與 assets/audio/placement/；按鈕 hover.mp3／卡片 card_hover.mp3 走 Master，基礎增益皆為 click 的 25%，單聲道避免疊音；手牌與展開商店使用穩定的 hover index 變更觸發，遺物卡採卡片聲，停留同卡及停用項目不重播；設定跨場景保留，本次執行結束不保存。本輪不 commit／push。

- 2026-11-07 本次授權：完成 origin/main → experiment/routing-sandbox 的既有 Merge、驗證與 Merge Commit；不 push。已比對目前 index／工作目錄與原始合併樹完全一致，沒有本次未提交修改或新 stash；保留兩份歷史 stash，不重複套用。
- 本次介面整合沿用 Sandbox 的集中頂列、聚合遺物數量／點擊詳情、時間線、出生通知與持久遭遇紀錄；加入 main 教學、三類進度頁、開波對話框、Tab／Esc、左右鍵鏡頭與新版素材。進度頁的敵人沿用遭遇解鎖，舊六種敵人 ID 載入時映射新 ID。倍速保留 Sandbox 1／2／4，Tab 與點擊使用相同循環。獨立 relic_inventory 場景保留供工具使用，正式關卡使用頂列，不重複顯示兩列。

- 2026-11-06 最新 Git 授權：使用者要求「git更新並push到雲端」，授權提交本輪 UI Slice A、頂列／時間線及集中置中修正、資源、相關測試與文件，並正常推送 origin/experiment/routing-sandbox。開始 HEAD 為3f692fe，fetch後本分支與追蹤分支同步；未合併 origin/main 的其他更新。下方 UI 階段的未 commit／push 為此次授權前的歷史；不操作 main worktree，不自行 merge／rebase／reset／clean 或強制推送。
- 2026-11-05 前次 Git 授權：使用者在 Art Slice F 完成後要求「git更新 並 push到遠端」，授權提交目前累積的 Modeling Skill、建模來源、Art Slice D／E／F 資產與整合、測試及文件，並正常推送 origin/experiment/routing-sandbox；首次推送遇遠端新增兩筆提交而分岔，使用者再以「好」明確授權本次合併遠端分支後正常 push。此為本次 merge 的例外授權；各實作階段的不 commit／push 註記為此次授權前的歷史。可重建 ZIP 與 Blender 自動備份留本機並忽略。仍不改 main worktree、不擅自進行其他 merge／rebase／reset／clean 或強制推送。

本文件供接手本專案的 agents 閱讀，彙整截至目前已記錄的遊戲設計、實作決策與工作約定。新討論產生或修改共識時，更新對應段落；被取代的決策應明確修正，避免同時保留互相矛盾的規則。這不是逐字聊天紀錄，也不把尚未確認的想法寫成既定需求。

## 文件分工與判讀

- `AGENTS.md`：供 agents 使用，集中保存目前為止的討論結果、設計限制、工作方式與必要背景。
- [README.md](README.md)：供人類閱讀，說明核心遊戲體驗、目標、目前進度及基本操作。
- [docs/architectures.md](docs/architectures.md)：說明專案結構與系統責任，維持目錄／模組層級，不列逐檔清單。
- [docs/systems.md](docs/systems.md)：上述共識的詳細補充，保存演算法、UI 行為、參數語意及驗證入口。修改相關系統前一併閱讀對應章節。
- [docs/HANDOFF.md](docs/HANDOFF.md)：階段交接入口，保存核對日期／HEAD、完成範圍、重要檔案、已知限制及本次／歷史／未執行的測試。新工作階段先核對實際 Git 狀態，不把快照當永久現況。
- `reports/` 是歷史證據，不是目前設定或本次測試結果。遊戲數值以目前 Resource、場景覆寫及程式為準，不從舊報告恢復平衡值。
- 區分正式關卡與獨立試驗場景。舊試驗場景的自動生怪、右鍵單塔工具或起點切換，不代表正式關卡操作。
- `card-tower-defense` 是部分素材的原型來源，並非本專案執行依賴；不要將該專案的路線分配、階段規則或其他約定直接套用到這裡。

## 遊戲方向與現況

- Begins With a Road 是從雲海上的一條道路開始，以建造卡同時擴建道路與防禦塔的 3D 塔防。決策核心是卡牌、道路形狀、塔位、火力與兵種路線偏好的組合。
- 玩家目標是防守終點、應對所有 ACT 的波次；路網必須連通，不能完全封死入口到終點。Phase 5 已有防線生命、勝敗與重新開始；保存通關 ID 與敵軍圖鑑解鎖 ID，沒有進行中存檔。
- F5 正式入口為 `scenes/menus/boot.tscn`，共用顯示預熱完成後進入 `scenes/menus/main_menu.tscn`；選「開始遊戲」進入選圖頁，先選第一關「第一條防線」（完成後解鎖邊境前哨）、按「下一步」調整本局設定，再按「開始作戰」進入 `scenes/level.tscn`，載入所選 Level Resource。教學為 1 ACT、3 波，第 3 波收尾直接通關，不選遺物；Frontier 為五個 ACT、每個三波；第 3／6／9／12 波後各選一次遺物，第 15 波敵人與在途攻擊結束後勝利，不發第五件遺物。
- 開始選單參考原型的左側標題／操作與右側雲海折線橋景；所有標題、徽記、按鈕、58 格新路面橋（Bridge/Tiles GridMap）、端點、相機及雲層均明確保存於 `.tscn`，動畫保存於 AnimationPlayer，不在執行時程序生成選單或地形。選單只持有呈現與設定宿主，不初始化波次、商店或導航。開始遊戲先開啟地圖選擇頁；關卡來自 assets/data/levels/ 及子目錄的 LevelDefinition，新增 .tres 即自動列入；超過一張啟用左右箭頭，草稿與未解鎖關卡可瀏覽但不可開始，不把獨立試驗場景自動列為正式關卡。選圖頁沿用無面板文字、僅變黑、不縮放的 hover、底線及雲海，中央為正交的唯讀地形預覽，長軸在畫面中保持水平，預覽 Zoom 為 1.0（較原 1.25 縮小 20%），Bottom Clearance 為 280px，地圖名稱／資訊區整體上移 60px；下方為名稱、由 Level 讀取的 ACT／波次數及返回／下一步；同一個 MapSelection 場景內接續本局設定，再按開始作戰切換關卡，不建立 dialog 或更換選圖場景。步驟標示保留選圖／本局設定／開始；按下一步僅把地圖名稱下方的固定描述區替換為兩欄、兩排的選項區，左上難度、右上起始手牌、左下額外事件、右下暫定提示；欄間距 64px、排間距 24px，選項字級 18px、最小高度 32px；每欄把整組內容置中，欄內各列與提示維持左對齊，同欄標籤使用依語言計算的共用寬度，讓選項起點一致；保留標籤左側 12px 透明內距，中央有僅於選項步驟顯示的 1px 淡青垂直分隔線，返回反向還原；地圖、相機位置／倍率、頁面標題、地圖名稱／箭頭與底部按鈕的位置及尺寸皆維持不變，不重新排版整頁或改變取景留白。難度（輕鬆／標準／挑戰）中「挑戰」已生效（見 2026-12-01 挑戰難度條目），輕鬆、起始手牌（隨機／固定）與額外事件仍只供流程預覽；值由獨立字典隨 launch_requested 發出，難度存入 LevelLaunch.difficulty，不套用引擎設定或改寫 Level Resource。返回／Esc 逐步回退，滑鼠返回保留被點擊按鈕的焦點與底線展開，不強制搶回下一步；只有焦點已隨選項隱藏或不存在時才回到下一步。回選圖保留暫定值，再返回才回主畫面；新主畫面實例恢復預設值。地形預覽直接引用正式地形，不初始化模擬、商店或導航；預覽改為單一共用場景，選中時才實例化 Level.terrain，切換時釋放舊地形，停用腳本樹回呼、處理與碰撞；不用逐地圖建立選單資料、預覽或遊戲場景。較長的 Z 軸地圖以展示相機轉 90° 維持水平，介面位置與樣式不變。所有 Level 共用 level.tscn，一次性交接所選 Resource；重新開始仍保留選中 Level。第一波維持手動開始；無存檔時不顯示繼續遊戲。主畫面使用共用設定頁，語言／抗鋸齒／靜音於本次執行跨場景保留；設定關閉返回開始選單，Web 隱藏離開。主場景與橋景分別是 `scenes/menus/main_menu.tscn`、`scenes/menus/components/menu_stage.tscn`。
- `main`、`9x9`、`11x11big` 保留作為共用場景／獨立試驗入口。正式地形由關卡引用，起終點與道路一起在地形場景中編輯。
- 採用 Godot 4.7.2、Compatibility 渲染器與 C++17 GDExtension，目標包含 Windows 與單執行緒 Web。新增顯示功能需維持此平台方向。

## 關卡、波次與輸入

- Level 的 Level Id 是穩定的解鎖／通關 key，空白時使用 levels/ 內相對檔名；Required To Complete Levels 為前置 ID 清單，必須全部完成。用字典與鄰接清單、Kahn 一次 O(V+E) 檢查 DAG 並逐層產生拓撲列表，同層 sibling 按 ID 字典序排列，完整建立含排序為 O(V log V + E)，不再手動設定順序；前置一定先於後代，通關不改變索引。重複邊去重，重複 ID、缺失前置、循環及依賴錯誤分支的關卡保持鎖定，留在正常 DAG 之後按 ID／資源路徑排列，不影響正常分支。選單顯示「未解鎖」與尚未完成的前置名稱，封鎖下一步及內部啟動。只在目錄重載／通關事件更新狀態，不逐幀搜尋依賴。完成最後一波保存 ID 至 user://level_completion.cfg，跨啟動保留；中途返回、重新開始或關閉不記通關，無進行中存檔。新增與 ID 規格見 [關卡說明](assets/data/levels/README.md)。

- LevelDefinition 保存穩定 ID、前置 ID、Terrain、ACT、可選的 Tutorial 引用，以及 Phase 5 的 base_health／starting_gold／opening_shop／reward_final_act；移除獨立 Title、Title Key／Description Key，由 ID 推導 ui.maps.title.<id>／ui.maps.description.<id>。起終點完全由 TerrainEndpoint 讀取，不保留 Starts／Goal、Use Terrain Endpoints 或 Marker Height。端點的 Height Offset 控制模型相對格子表面的垂直偏移（預設 0.0305），ACT 新增入口及其預覽沿用第一個地形入口在 GridMap 局部座標中的高度偏移。

- 開場採全白品牌畫面：左無框 Godot 機器人（assets/godot_mark.svg）、右 assets/team_icon.png；兩者各占 200px 欄位，機器人在欄位內置中並縮至 75%（150px），使兩圖中心與畫面中央等距，兩者以 75% 不透明度在白底上呈深灰色（Row 的 modulate 與 shell 的 opacity 須一致），版面由 IntroLogos 定義。Web HTML shell 在引擎尚未能畫時只顯示兩個 logo，沒有文字與進度條，失敗才顯示訊息，必須同時收到引擎啟動完成與首個 native draw 通知才移除；shell 以 canvas_items 同比例（1152×648）重現位置，兩張 logo 是 base64 內嵌副本；改尺寸、間距或素材時須同步 shell，否則換手會跳動。Boot 維持相同畫面，下方加更寬更細的進度條與小字（LoadingDisplay.compact）；沒有確切工作數時隱藏進度條。交接主選單時 ScreenTransition 以 intro 模式接續不透明白底，主選單首次繪製後 logo 先淡出，白底再淡出到主畫面。隱藏的 IntroLogos 會錯過 Web 畫布首次改尺寸，顯示時必須呼叫 refresh()；此問題只在 Web 出現。Logo 開場淡入 0.8 秒：Web 由 shell 的 CSS 動畫播放（主執行緒阻塞時仍能動），Boot 不重播；桌面由 Boot 淡入。選圖進關卡的讀條與一般選單切換維持白底，雲海載入畫面試過後已撤回。桌面關閉引擎預設 splash。

- 共用顯示預熱在啟動場景、主選單出現前完成：明確配置相機、與關卡共用的 Environment、同設定方向光、原 renderer 及白色載入介面，不初始化敵群、導航、商店或關卡。DisplayWarmup 依材質設定、網格格式、一般／MultiMesh 繪製、蒙皮／blend shape 與陰影挑代表，不按兵種名稱硬編；原三種兵共用 GPU shader 與頂點格式，只需 Soldier 一個兵種代表；新六種兵帶有獨立模型腳本，保守地各自預熱。啟動場景另明確繪製塔底座的純顯示網格，涵蓋世界共用色盤材質；移除舊 CPU 模型後不能把其原本附帶涵蓋的編譯延後到進關卡。未知腳本或非變換動畫軌採保守場景區分。代表在主 viewport 實際繪製後清理或隱藏；服務保留代表 Resource、世界材質網格與完成紀錄，切場景後重用 shader／材質。快取包含 viewport、MSAA、Environment 與可見光源／陰影組合；條件改變或新組合由關卡補漏，不用單一布林值永久跳過。
- 地圖選擇確認作戰後，白色轉場中顯示極簡載入介面，完成關卡準備才淡入遊戲。場景載入尚無確切工作量時只顯示狀態；已知階段按「入口圖就緒＋第一波各兵種／入口候選池＋尚未準備的顯示代表」推進細進度條；Frontier 第一波以目前 Resource 為準（恢復的本地編成目前只有 Quickfeet）；候選池依兵種／入口各準備一次，顯示工作量依尚未預熱的代表動態計算，包含 Phase 5 Boss。啟動與轉場共用 LoadingDisplay，不當成剩餘時間或 shader 編譯百分比。ScreenTransition 透過可選準備方法及進度回呼協調，不直接引用敵人或導航。準備不加入敵群、不分配配額、不消耗 RNG，不增加移動階段工作。準備期間停用關卡 processing、攔截輸入並拒絕開波，完成後恢復原模式，第一波仍手動開始。失敗或目標中途離場時恢復來源場景並清掉遮罩；啟動預熱失敗仍進選單，由關卡重試未完成組合。Headless 略過 GPU 預熱；直接執行 level 的偵錯入口保留原行為，直接開主選單會在進關卡補漏。單項同步編譯仍可能暫停載入畫面，未涵蓋的新特效仍可能首次停頓。

- Level → ACT → Wave → SpawnGroup 以 Resource 編輯；波次編輯器分別選擇 ACT 與其波次，可新增／刪除 ACT、波次及編輯各 ACT 的「結束後新增出生點」checkbox（預設勾選）。新 ACT 附一個波次，新波次附獨立的預設兵種群組；可刪到空白再新增，無效資料不可儲存。結構、選項與群組編輯皆支援原生 Undo／Redo、儲存重載與未儲存追蹤，刪除後復原保留原資料及選取；群組拖曳吸附與預覽保留。
- 出生時間使用整數刻度，每格 0.25 秒。群組可重疊或留空檔；還有未來群組時不能因場上無敵人而結束波次。正式排程慢幀會補上到期批次。
- 每波準備期無時間限制，包含第一波都必須由玩家手動開始，不倒數或自動進攻。點擊「開始下一波」後有 1.5 秒開場等待：時間線在前 1 秒以 ease-in-out 推進到下一節點，再停 0.5 秒。
- 開波不給額外金幣，只保留各波完成時的獎勵；Level Resource 不再提供準備倒數、自動開第一波或提早開始獎勵設定。
- 進入開場等待立即取消選牌與預覽、收起手牌、停止建造與商店交易；戰鬥保持鎖定，波次完成後恢復。關閉商店不能解除階段鎖定。
- 每個 ActDefinition 各自保存 add_start_after_completion（預設 true），不再使用 Level 的全局擴張開關。完成該 ACT 且還有下一個 ACT 時，勾選才先選擴張方向與新增入口，期間禁止放塔與開波；完成後或未勾選時進入不限時、手動開始的下一波準備。最後 ACT 直接完成關卡，不額外新增入口。
- 地形必須帶有至少一個入口、恰好一個終點；端點不可重疊、必須位於可連通道路。多入口依場景樹順序編號；缺失端點回報設定錯誤，沒有關卡座標備援。
- Phase 5 Frontier（第二關）保留五 ACT／十五波，新增入口改為全局每 5 波完成後觸發（第 5、10 波），第 15 波直接勝利。LevelDefinition.expansion_wave_interval=5 覆蓋 ACT 旗標；0 保留舊 ACT 規則。時間軸每波均保留圓點，遺物與入口事件各自插入獨立節點，遺物雙菱形／入口門形加號，不再取代 ACT 最後一波。
- 倍速為 1x／2x／4x，Tab 或頂部倍速按鈕依序循環，按住不連續切換。遊戲中的 Esc 有選取戰場單位時先取消檢視，否則在 GUI／卡牌取消操作之前切換暫停／繼續；設定頁中 Esc 仍只返回暫停選單。暫停中的 Tab 保留選單焦點導覽，不切換速度。按下暫停立即停止模擬並鎖住遊戲輸入，不經過減速過渡；暫停仍可平移縮放鏡頭，但頂部倍速與暫停按鈕立即停用且不回應 hover；透過右下繼續遊戲或 Esc 恢復。手牌與商店以實際 0.35 秒收至畫面下方，並同步淡入由場景設定透明度的白色遮罩；恢復時反向還原，接續原進度、選牌及商店展開狀態。
- 鏡頭採左鍵平移、右鍵繞畫面中心旋轉；兩者都在 GUI 前捕捉，移動達 Orbit Drag Threshold（預設 4px）才視為拖曳，未達門檻則在放開後遞送原按下／放開事件，保留左鍵放塔／UI 點擊及單擊右鍵旋轉卡牌。左鍵只從卡牌以外起拖，手牌、商品、牌背與重刷牌（含停用牌）的實際命中範圍保留卡牌操作；捕捉後可跨過卡牌／價格／其他 UI 持續平移，放開即停止。右鍵可由地面、天空、卡牌或其他 UI 起拖，依滑鼠繞中心的角差旋轉；捕捉後跨 UI 仍持續，不觸發卡牌或商店。未超過最高轉速時，畫一圈對應同向一整圈，只改方位，不改仰角、距離、縮放及地形；中心 Orbit Dead Zone 預設 16px 忽略角差。Maximum Orbit Speed 預設 360°/s，依實際時間限速，不受倍速／暫停影響。角速度以同一指數響應加速、反向及減速，Orbit Smoothing Seconds 預設 0.15 實際秒消除 99% 速度差；每幀取用後丟棄輸入，不累積待轉圈數，停下／放開後目標速度歸零並沿原響應停止。新鏡頭手勢、離窗、失焦或 navigation lock 清除捕捉與角速度，須重新按下才開始；中鍵不控制鏡頭。暫停時仍可操作，滾輪縮放及方形平移中心限制保留。
- 暫停選單包含繼續遊戲、重新開始、設定與回到主畫面。各項右對齊，hover 時以實際 0.2 秒二次 ease-in-out 左移 12px，文字變黑但不縮放，移開反向還原，不使用 hover／focus 橫線。固定外層保留原命中區；共用範本位於 levels/components/pause_menu_item.tscn。重新開始重載目前場景，重置進度、手牌、敵人、金幣與 1x 未暫停狀態；回到主畫面會結束目前關卡，舊關卡保持暫停直到白色過渡遮住並移除，再次開始建立全新進度，語言與顯示設定仍保留。設定頁面以獨立 Control 場景與暫停選單共用主 viewport／CanvasLayer，避免子視窗取樣模糊：左側分類清單，中間左 key／右 value 的可捲動選項，最右側垂直捲軸。設定頁面透明無白色面板，進入時以實際 0.2 秒加強原有白色遮罩（LevelHUD 的 Settings Veil Alpha 預設 0.82），返回還原場景原值。頁面內分類、返回及選項共用透明文字按鈕：hover 僅將文字變黑，維持 Light 字重、原尺寸與命中範圍；移開恢復原字色，不縮放。Noto Sans TC Light 的字型匯入 oversampling 維持 0.0，依 viewport 自動取樣；固定 4 倍取樣因一般文字過細與邊緣破碎已撤回，不以全域字型匯入變更處理局部 hover。設定／主選單與暫停按鈕均啟用隨 scale 取樣，保留原字重與布局。此共用行為也套用開始選單；開始／設定／離開與選圖的返回／下一步／開始作戰共用相同字色規則，不為個別操作單獨覆寫金色；失焦回到一般青灰色。一般按鈕 focus 底線以實際 0.2 秒由中央漸展、失焦反向收回；分類、radio 與 checkbox 的底線只表示選中值，取消時即使保有焦點也收回。radio 不畫圓點，checkbox 為純文字開關，不畫方框或勾。切換語言以翻譯 key 原地更新文字，不重建控制項，保留焦點與底線動畫進度。優先使用文字 radio，舊 dropdown 資料也呈現為 radio；目前提供語言、抗鋸齒、靜音及整體／BGM／戰鬥音效音量，立即生效但不跨次啟動保存。返回／Esc 回到暫停選單，保持遊戲暫停。頁面以資料與 signal 介面隔離實際設定套用，不依賴關卡，由主畫面與暫停共用；開啟期間由全畫面透明 Control 阻擋背景點擊並限制鍵盤焦點；LevelHUD 依頁面可見性使用鏡頭的通用 navigation lock，停止已有手勢與角速度，防止背景平移／旋轉／縮放及延後點擊。返回或移除 HUD 時解除鎖定，設定元件不引用關卡或鏡頭。
- 主畫面、地圖選擇與遊戲之間共用約 0.5 實際秒的白色過渡：0.25 秒變白，完整白畫面下切換，再用 0.25 秒淡出；載入期間保持白色。獨立 ScreenTransition Autoload 場景只負責遮罩、過渡與輸入攔截，不決定關卡規則；過渡不受暫停或倍速影響，期間阻擋滑鼠、鍵盤、鏡頭與重複切換；離場鎖定由過渡層與宿主狀態守衛處理，不把文字按鈕改為 disabled，避免字色或動畫突然變化。暫停文字 Theme 的 disabled 樣式也保持透明，不回退到引擎預設灰底。主畫面「離開」仍為關閉遊戲。
- 關閉視窗／移除關卡時，敵人 `tree_exiting` 也可能觸發波次完成；關卡已排程刪除或 HUD 已離開場景樹時，不再推進下一波。HUD 的準備期更新與世界投影須忽略離場後的呼叫，避免在清理期間讀取空 viewport。

## 第一關：雲海警報

- `assets/data/levels/tutorial.tres` 保留 tutorial ID，改為兩幕六波的正式首關，沿用關卡目錄／解鎖，通關下一關直接進 Frontier。F6 入口 `scenes/levels/first_campaign.tscn`，每次進入或重玩先選完整／略過引導；正式入口會保存通關，測試另用隔離存檔。
- 第一波由兩名臨時護衛與每波射擊迎敵：五鼠各 25 HP、波速 0.8；完整引導在到齊後停住 Wave／Combat，空射重試不扣牌，取消可重選。成功命中恢復，波後正常清理友軍。
- 波一後依真實哨塔價＋交叉火力價＋一次刷新＋10 餘額補足金幣（現為 92），另給迫擊砲、弩砲、兵營三張施工卡；兩種引導模式資源相同。TutorialCardRecipe 只存塔與配方，沒有教學固定價格。
- 完整引導依序為開場鏡頭／第一發法術／六塔真實攻擊與射程示範／買哨塔、放置、撤回、轉向重放／一次刷新與購買交叉火力／五塔成形、基地升級／實際新法術／第 3 波後遺物與自由選新入口／第 5 波事件／第 6 波勝利。後半段自由使用商店、法術、建造與撤回，準備期可重看塔種。首次五塔快照與各升級發牌沿用正式規則。
- 教學政策同時守衛 UI 與真實操作入口；購買進度依成功交易與持牌判定，刷新只在對應步驟推進，買完未放牌不能被刷新訊號拉回購買。取消、失敗及撤回按實際結果恢復；舊對話 revision 與同幀重複點擊被拒絕。
- TutorialDefinition／Recipe 管補給資料，TutorialSteps 定義對話與焦點，TutorialDirector 編排狀態與政策，TutorialDialogue 只呈現。六塔示範使用隔離 Main 戰鬥子樹、正式模型／射程／攻擊，不接經濟、圖鑑、升級或撤回；結束／重播／離場清理並還原鏡頭。第一關事件池引用既有補給、寶石事件，其他關卡事件池不改。
- 完整流程、經濟、根因與證據見 [docs/tutorial_campaign.md](docs/tutorial_campaign.md)；人工及有界 headless 入口見 [tests/tutorial/README.md](tests/tutorial/README.md)。舊三波／五步／hologram 指定格與教學專用結算條目為歷史規格。
## 進度頁

- 「進度」是唯一的塔／敵軍／遺物目錄，取代遊戲內左側敵軍情報按鈕與暫停選單的敵軍圖鑑；主畫面與暫停選單都可開啟，繼承 settings_page 的外殼、捲動、Esc 與焦點。頁面分三欄：左側「我方防禦塔／敵軍／遺物」，中間條目（40px 圖示、名稱，遺物另有使用情境，列高 52px），右側詳情（數值、特性與描述只在此顯示）。點擊條目前詳情只顯示提示，切換分類會清空；塔與敵人以 24°/s 緩慢旋轉的實際模型呈現（scenes/progress/components/model_preview.tscn，共用 enemy_model_preview.gd，以實際時間轉動，不受遊戲暫停的 time_scale=0 或倍速影響），遺物顯示大圖示，未解鎖敵人顯示「?」且不揭露資料。敵人詳情文字沿用 enemy_codex_text.gd。塔清單在 ProgressCatalog.TOWERS 明確定義，須與 card_shop.tscn 的 catalog 同內容同順序（回歸檢查）；敵人沿用 TroopCatalog 自動發現與 sort_order。ProgressCatalog 從 TowerDefinition／Troop 讀名稱、圖示與數值：塔描述與特性在翻譯 key tower.<id>.description／tower.<id>.traits（特性以 | 分隔），敵人描述沿用 ability_text／ability_text_en，特性由 tags、減傷與硬性選路產生。遺物直接讀 assets/data/relics/catalog.tres 的順序，名稱下方以 RelicDefinition.usage_text()／icon_color() 用對應色小字標示塔名或「通用」，三選一卡片共用同一標示（12px，塔色加深 45%）；可重複者列持有上限；專屬圖示套塔色，通用保留原色。全部條目直接顯示，沒有解鎖或遇敵紀錄。塔與敵人圖示都無底板，以 ui_icon_mask 套 accent_color 加深 45%，與手牌／商店一致。敵人圖示一律是 assets/sprites/enemies/<troop_name>.png 的 64×64 白色遮罩，顏色由 Troop.accent_color 分配且各不相同，開波提示共用 Troop.icon_color()，波次編輯器直接以 accent_color 調色；不再使用 SVG 或 sprites/troops/。

## 卡牌、商店與放置

- BuildCard 可組合 TowerDefinition 與 TilePreset，或單獨引用 TrafficStructureDefinition；兩者互斥。初始手牌預設三張；可指定固定卡牌，否則先抽塔，再按該塔自己的地塊候選權重抽配置。
- 地塊是獨立 `.tres`，名稱為人工設定。塔可共用配置並使用不同權重；權重為零、失效檔案與空項目不參與抽取，沒有有效候選的塔不參與抽牌。
- 塔占格與地塊道路一起旋轉，使用 90 度順時針步數與同一 anchor。成功放置才消耗卡片，失敗保留。
- 手牌同時支援點選後點地圖，以及按住卡牌拖到地圖放開放置。手牌起拖超過 8px（Hand 的 Drag Threshold）才進入拖放；單純點按保留同卡切換選取。拖曳沿用 hologram、R／右鍵旋轉及權威放置檢查，拖已選中的牌保留旋轉。有效落點只提交一次；拖到任意可見卡牌（自己、其他手牌、商品或牌背，包含停用牌）上放開會取消目前選牌與預覽，保留卡片，不觸發落點卡牌；無效地塊或其他 UI 上放開則保留選取，也不觸發 UI。Esc／取消選牌、暫停、開波、商店／ACT 鎖定、離開視窗或失焦均取消拖曳並吞掉剩餘放開事件。手牌捕捉按下與放開，滑鼠移動仍交給 GUI 更新 hover；不啟動鏡頭平移或旋轉。
- 候選快照必須包含整組新增道路及塔障礙，再以 BFS 驗證所有入口到終點連通。不可用修改前道路判斷跨橋卡是否封路。
- 道路可合併既有道路並保留參數；新道路遇到已建塔的完整 footprint 時自動裁切，不新增該格或接口，預覽／驗證／提交共用 card_ground。新塔體重疊仍拒絕，石地／端點／設施／兵營駐點保護保留。所有塔牌經 construction_plan，裁切後驗證所有入口與固定行程；塔完整 footprint 排除於導航快照之外，底下的歷史地塊紀錄保留。拆塔刷新鄰格接口，升級不重鋪道路。
- 預覽不是提交權威；點擊時重新驗證，並保護待生成／存活敵人的剩餘固定行程。失敗不可留下部分地塊、塔、威脅或 revision 變更。
- 放置卡牌時同時顯示綠／紅 hologram、獨立塔體／道路格面與淡金色連續攻擊色面，圓形畫圓盤、格形只畫聯集外輪廓，包含空地上的完整範圍，遊戲預覽不畫道路接口線；共用可編輯範本為 scenes/cards/components/card_preview.tscn 的 Ground／AttackArea 節點，填色與邊框顏色可在 Preview Inspector 設定。只在換格、旋轉或失效時重建，不因停留計時每幀重建。
- 批次地塊一次提交並刷新相鄰接口、塔影響與導航。預覽在換格、旋轉或失效時更新；不可每幀重建路線池。
- 商店每波完成後發一次獎勵，一般商店只抽四張防禦塔，單排右端保留原重刷牌；輔助設施暫停供應但資源／抽取工具／放置效果保留；開關不重抽，購買不能重複扣款，全部候選失效時不扣重刷費。
- 塔種抽取使用洗牌袋，地塊依各塔權重獨立抽取；商店 RNG 與敵人選路分開。卡牌保存抽出時售價，重刷不改已入手卡片。
- 商品買走後向右靠攏，手牌保留原卡面實例。快速購買／收合接續現有動畫；動畫中的點擊與商品索引需防止錯購。

## 道路、尋路與兵種

- 地圖使用整數格座標與四向接口；模型 1×1 格，石地與斜角不連通。道路保留雙向、平行分支及環。
- GDScript 管理資料、失效與協調；C++ 管理入口圖、寬區局部搜尋、候選探索、批次逐格展開／去環／資料重建、去重評分、機率表與批次配額索引，以及編輯檢查。GDScript 保留 Resource evaluation、快取生命週期、波次排程與畫面協調；不逐候選跨原生邊界。BFS 放置檢查不決定敵人路線。
- 一般 Cost 兵種使用有限候選池（Phase 4 硬性規則另見下節）。先共用中性幾何候選，再以兵種正成本探索補充；每條節點路線只取有限個局部同成本代表。建立候選池時對完整逐格行程以堆疊與格子索引表做 O(L) 去環，保證同一路線不重踩格子或實體邊；同步重建路長、實際經過的 vertex、分段與格子索引，再按去環結果去重、以原始 evaluation 評分及建立 Uniform／Softmax 配額。去環只在建池執行並快取，出生與敵人移動不做去環，也不改已固定的當波行程；原生節點路線仍是探索來源，最終分段 ID 依保留的逐格走法識別，不假借被剪接前的 native edge ID。
- 原始 evaluation 可正、零或負；搜尋時平移成正成本，最後以原始分數加總評分。起始格不計費；拒絕 NaN／無限地塊分數。
- 僅保留 `score - min_score < threshold`；等號排除，INF 停用門檻，0 不保留候選。最佳分數是池內最佳，不保證全圖最優或列出所有同分走法。
- Dijkstra 加道路重用懲罰探索不同候選，正反向共用實體道路計數。search_budget 是搜尋次數，不是保留路線數。連續停滯後的一輪中繼補路也不保證完整覆蓋。
- 不使用全域 DAG、ZDD 或 Yen；局部最短路 DAG 僅壓縮同分走法。候選方向聯集可能有環，不得讓敵人在聯集中任意選邊。
- Soldier 預設 Uniform；Quickfeet／Heavy 預設 Softmax，分別偏好低／高威脅。路線模式由 Troop Resource 設定，不恢復舊下拉選單。
- Uniform 對保留候選提供等基礎權重；臨時設施再修正權重。Softmax 使用穩定的 `exp(-(score-min_score)/temperature)` 權重。每波以 `index / total` 對應累積機率區間，固定配額後打亂出發順序，並非每隻獨立隨機抽選。
- 同兵種、同入口的出生群組共用整波配額；各起點持有獨立計畫與機率表。開波依每個兵種／入口批次準備一次計畫及全部配額，不逐隻重新查詢與複製計畫摘要。相同候選的路線資料與世界座標在該次波次建立中共用唯讀 packed buffers，敵人的路線字典、數值與移動進度仍各自保存；世界座標快取不跨次建立沿用，保留當波快照且避免地圖變換失效。預覽不能消耗實際出發順序的隨機數。
- 正式 plan_for 只回傳輕量計畫摘要；最終候選的 nodes／edges／steps／directions 聯集與統計由 debug_summary_for 明確請求後才建立並快取，不在一般建池或批次分配時掃描全部路線建立除錯資料。
- 開波時固定全部待出生敵人的行程、血量及速度。之後修改地圖／評分只影響未來波次，不改寫既有快照；敵人移動期間不尋路。
- RoadEditGuard 透過 Tarjan／block-cut 與並查集延後不影響有效路網的死路新增重建；新增死路仍立即擁有地塊資料。刪除、任意改接口或移動端點需明確完整重建。
- 每格一份 TileParameters，每張地圖一份 store；store 管理座標、成本快取與失效，不負責尋路。成本變更與道路幾何變更分別失效。
- 新增兵種使用 `assets/data/troops/` 的 Troop `.tres`，由 TroopCatalog 自動發現，不為每個兵種新增腳本子類別或硬編目錄。缺失的兵種不能偷偷替換後開波。
- 敵人技能是 Troop.abilities（Array[EnemyAbility]）中的獨立 Resource：每種技能一個類別（scripts/enemies/abilities/，目前 HealAbility／TauntAbility／SabotageAbility／TrailAbility），@export 為設定、一般變數為單隻敵人狀態，提供 start／update／stop、taunt_rank、is_casting、describe 與 configuration_error。預設在兵種 .tres 內嵌；需多兵種同步調整時才另存共用 .tres（建議 assets/data/troops/abilities/），共用檔改值會影響所有引用者，個別差異用 Inspector 的 Make Unique。開波時 Troop.combat_snapshot() 為每個待出生敵人 duplicate() 一份技能並固定減傷與基地傷害；EnemyAbilities 只驅動各技能並提供附近敵人、塔、距離、格子、光束與能力環查詢，不再保存技能參數或狀態；需要跨敵人共享的每波資料用 service(script) 建立一份輔助節點（放在地圖旁、沿用地圖 transform），每幀 update、波次結束 clear。減傷、護盾、速度、飛行高度、基地傷害與近戰仍是 Troop 數值，不做成技能。新增技能只需新類別，加入兵種的 Abilities 清單即可；空項目忽略。

## Routing Sandbox Phase 2：臨時交通設施

- Troop 使用互斥的 body_size（small／standard／large）及可複合 tags；has_tag 統一查詢，tags 中的體型字串不覆蓋 body_size。舊資源預設 standard＋ground；Soldier／Quickfeet／Heavy 分別 standard／small／large，皆 ground，Heavy 另有 armored。不變更原生命、移速或戰鬥資料。
- TrafficStructureDefinition 獨立於 TowerDefinition；旗幟在鄰路空格，模型附一格石地與支柱，預覽／正式模型共用且隨設施移除；四向相鄰影響 ground ×1.5；拒馬／窄口覆蓋既有道路，Phase 4 起分別影響 small＋ground／large＋ground ×0.5，預設售價 3、壽命 3 波。範圍、標籤、倍率、壽命、模型及雙向共存群組由資源設定。預設設施互斥，不占用導航格、不修改道路 Tile；塔、兵營駐點、端點、道路新增及 ACT 延伸均保護設施占位。
- 每座設施對一條完整候選路線最多作用一次，跨設施乘法疊加。保留原候選搜尋、嚴格 threshold 與成本；在 Uniform／Softmax 基礎權重上使用 log 倍率後穩定正規化，再用原 index／total 配額。倍率非有限或負值無效，全零權重沿用無可用路線處理。有限候選及 threshold 限制保留：不重引入被排除路線；預覽無實際流量改變時明示限制，不畫假箭頭。
- TrafficStructures 由 TowerMap 持有；放置時快照效果及初始壽命，開波記錄參與實例，完整波次結束才減一。第三波結束清除實例、占位及權重；跨 ACT 保留剩餘壽命，最後一波仍扣除，提前刪除與卸載亦清理。準備期 Hover 已建設施顯示剩餘波數。所有現有固定行程保持不變。
- UI Slice A 起一般商店只使用塔池洗牌袋，商品索引 0–3；輔助池 API 與資源保留供工具使用，不作無有效塔候選時的備援。初始手牌仍抽塔；重刷四張只扣原費用，保留牌背、翻面、插牌、靠攏及旋轉動畫。
- 候選效果透過 CardPlacement 訊號傳給既有 WaveFlowPreview，使用 WaveSpawnSchedule 的唯讀 modifiers 覆寫建立不洗牌配額；不改正式 effects，不消耗 RNG，不重建候選搜尋。換格、旋轉、revision 或設施變更才重算。取消、非法位置、UI、失焦、暫停或開波恢復正式預測／隱藏預覽。
- 保留 Phase 1 流動筆觸；新增的 ↑／↓ 只表示配額相對增減。僅在雙向接口驗證後度數至少 3 的岔路出口，依實際有向流量差及 minimum_quota_change（預設 1）顯示。入口／兵種篩選同步套用前後流量，標記為固定螢幕向上／向下，不表示敵人方向。增量箭頭以實際時間輕微上浮、減量箭頭下沉，循環接縫柔和淡出／淡入；Float Distance／Float Period 可調（預設 5px／2 秒）。外觀範本在 scenes/traffic/components/。
- 拒馬、窄口、旗子等交通設施目前沒有正式用途，tests/traffic 的回歸與人工場景已刪除；程式與資源保留但不再有自動驗證。不要把舊回歸對可編輯 main 地形／Quickfeet 數值的固定假設還原到正式資源。

## Routing Sandbox Phase 3：疊塔與本局遺物

- 同種 TowerDefinition 卡牌拖放或點選到已建塔任一占格時升一級，忽略 TilePreset，不加道路、不改方向／占格／固定行程／導航 revision；只消耗一張牌，不額外扣錢。一般 Lv.3 封頂，只有「成為主角」解除哨塔上限。保留冷卻、接戰、復活計時與塔／友軍血量比例。
- Hover 已建塔與升級短暫回饋共用一份螢幕對話框，塔名靠左、等級 Lv.n 靠右；兩者與「開始下一波」統一使用 Noto Sans TC Light、16px 青灰色文字（Color(0.2,0.36,0.38)），不加描邊，間距 12px。框體與下一波提示共用 scenes/interface/components/speech_bubble_frame.tscn 的淡色底、青灰邊框、切角與下方置中尖角；塔提示不設固定最小寬，依名稱與等級所需寬度貼合，左右內距 12px、上下內距 8px。尖角投影至塔上方，字體與框體不隨鏡頭縮放改變；只共用一個臨時實例，不為每座塔增加標籤，所有控制項不攔截滑鼠。使用獨立 CanvasLayer 7，高於開波提示所在的 LevelHUD Layer 6；重疊時塔提示顯示於上層。提示處理在暫停時仍可執行隱藏，遊戲暫停或宿主停用時不顯示，避免蓋住暫停／載入介面。
- TowerGrowth 獨立 Resource 保存每級倍率：一般射擊塔傷害 ×1.35、間隔 ×0.95；迫擊砲只增加傷害；兵營友軍生命 ×1.30、傷害 ×1.35，不增加人數；塔本體生命預設不成長。Lv.4 以上同曲線，溢位原子拒絕、不偷偷衰減；既有每塔每幀一次普通攻擊的更新上限保留。
- TowerMap 持有每局 RunRelics；catalog 為 17 件唯一專屬、4 件通用與 3 件基地遺物（見 2026-11-27 基地遺物），參數、名稱／描述／圖示與重複上限資料化。重開／卸載清除當局狀態，不修改共用塔／兵種設定。既有與新塔共享同一效果管線，不複製塔腳本。
- 遺物中英文說明採簡短、直覺、略帶個性的效果提示，沿用前幾件文案的語氣，不在玩家說明中羅列完整倍率、疊加上限或程式內部規則；詳細機制仍記錄於 Resource 與 docs/phase3.md。
- 遺物圖示由 Resource 明確引用：17 件專屬使用 `assets/sprites/relics/<id>.png`，4 件通用保留同目錄的 SVG。三選一卡面、邊框及圖示共用主色：專屬沿用塔的 accent_color 與手牌 icon mask／加深比例；通用保留 SVG 原色，以 RelicDefinition.accent_color 對應圖示灰綠主色。hover／pressed／選中停用回饋保持各自色系，逐卡複製 StyleBox，文字維持深色可讀。
- 遺物三選一為置中的三張 184×272px 卡牌，間距 20px，略大於 144×208px 手牌；圖示區 64px、名稱 18px、說明 14px，外部標題 24px。變暗遮罩覆蓋完整 viewport，包含頂部；視覺遮罩不攔截滑鼠，另由下方 80px 起的 Blocker 攔截背景點擊，讓頂部暫停仍可操作，不能藉由裁掉遮罩保留點擊區。
- Debug 版本的遺物三選一卡列下方提供「重新隨機抽選（Debug）」按鈕，release 隱藏且拒絕呼叫；只在等待選擇且未暫停時可重抽，選中回饋期間禁止。沿用 RunRelics.options 的三槽／唯一性／持有上限規則與獨立 RNG，只更新候選，不扣錢、不直接取得或解除階段鎖定；可與前次部分重複，候選池耗盡時保留原畫面。
- ACT 結束先等待飛行中砲彈全部落地；非最後 ACT 再三選一，之後才進入下一準備期或自訂關卡的入口擴張。最後 ACT 直接結算，只有 Level.reward_final_act 可另外要求最終獎勵（教學第 3 波使用此設定）。選擇及等待期間鎖住建造／交易／開波。通用、弱關聯、全池隨機各一槽；同次不重複，已持有專屬排除。弱關聯預設每件權重 1+0.25√塔數，空池回退全池；RNG 獨立。
- 機制共用 AttackPayload／CombatSystem：冰霜各層獨立 2 秒到期、強度 0.18 且遞減至最高 60% 減速；不改原 SlowEffect 合併語意。燃料依錨點幾何距離 5 格、每來源 +15% 加法，不支援自己。small／flying／boss 以 Troop.has_tag 判斷。
- 迫擊砲不提前瞄準、不追蹤；落地依實際三維距離結算一次傷害及爆炸，原目標／來源死亡不取消。每三發特殊彈半徑 ×1.8 且可傷友塔；塔死亡保留地塊和既有行程。大砲傷害 ×3、間隔 ×1.5、速度 ×0.5，確實加倍飛行時間。
- 空艇模型分為 FixedBase 固定底座與 Airship 艇身；六支砲管、砲口與後座組件都在艇身上。「出發」只移動 Airship，底座、建造錨點及朝向保持固定；索敵原點與右舷判斷取自移動艇身，移除遺物只讓艇身復位。預覽／威脅取巡航可達射程聯集，不每幀改導航；一般射擊及 6 秒一次的三連齊射都服從本體右舷限制。哨塔處決每 8 秒優先 large 普通敵人、排除 boss，沒有合法對象不消耗；支援攻擊將有效範圍乘 3，格形／圓形各自同比放大。
- 弩砲穿透使用實際直線幾何及每發命中 ID 去重；擊退沿原 waypoints 逐段倒退 0.3 格，接戰先雙方釋放。孤立傷害 ×2 的 3 格鄰塔檢查包含兵營、不含交通設施。兵營增援提供完整第三槽位；神射手讓所有未接戰友軍保留近戰並可遠攻 3 格。
- 17 件明細、通用倍率與限制見 docs/phase3.md。tests/relics 提供分階段回歸與獨立人工驗收場景；F7／B／F9 和右上可收合的「自由增添／移除遺物」面板僅在測試場景。補牌用 B 或面板的「補齊缺少的塔牌」按鈕，只依目前手牌的 TowerDefinition 補六塔中缺少的種類、每種一張，忽略 TilePreset 差異，保留原牌及重複牌，齊全不加牌，禁止綁 F8（Godot 停止執行），按住不連續觸發、暫停不補牌。面板內清單顯示目錄全部項目（目前 24 項），可捲動選取，支援逐份增減、說明、持有數／上限與結果，沿用正式唯一性／通用上限，暫停禁止增減。移除同步撤回持續效果、巡航、齊射及第三友軍並釋放其接戰；保留既有等級、已發放金幣、既有命中效果及在途攻擊快照。不要新增本次未討論的專屬遺物或把 UI 名稱當成機制完成。

- 已持有遺物使用集中頂列的 RelicBar，依種類排列並顯示疊加份數；hover 提示名稱／效果、點擊開啟詳情與使用情境。詳情向 HUD 借用暫停，與圖鑑、設定、進度頁互斥，關閉恢復原狀態。圖示不跟隨手牌位置或收合；專屬沿用遮罩與塔色，通用保留原色。三選一／一般暫停期間隱藏頂列，重開／卸載清除；不改效果、上限或 RNG。main 的獨立 relic_inventory 場景保留供工具使用，正式關卡不重複顯示。

## Routing Sandbox Phase 4：敵軍協同與硬性選路

- 沿用 Troop／TroopCatalog，新增鼠群（small ground swarm）、盾衛兵（large ground armored guardian）、血法師（standard ground support）、飛翼獸（standard flying）、偵查兵（small ground scout）、爆破手（standard ground saboteur）。能力、模型、圖示、體型、Tags、Path Evaluation 與 Uniform／Softmax 均為 Resource 設定；數值見 docs/phase4.md。Phase 5 已把九種普通兵種編入十五波，普通兵種數值未變，改以人數／時間／波次速度校準；歷史「只有一名盾衛試配」不再是現況。
- 鼠群預設 5 隻一群；每個 WaveSpawnGroup 在尾端可不足額，不跨編輯群組拼群。入口和路線均按群分配，同兵種同入口跨群組共用整波「群」配額；只洗牌整群，尾群保持尾端。每隻仍有獨立生命及完整固定行程。群內 1 刻度（0.25 秒）；群首間隔為 max(interval_ticks, cohort_size × cohort_interval_ticks)，鼠群模式不使用 batch_size 分拆群。一般兵種原刻度／batch_size 語意不變。預覽、列表與正式出兵共用 WaveSpawnSchedule，顯示總個體數。
- 所有兵種都由 Path Evaluation 決定路線，沒有 Route Rule 欄位。Tile Cost Reduce 決定路線如何合併地塊分數（越低越好）：Add 加總，走有限候選池與 strict threshold；Max 看路上最差一格，Min 看路上最好一格，這兩種由 reduced_routes.gd 與原生 RoadReducedRoutes 精確求解。三者都共用 threshold、Uniform／Softmax、交通倍率與配額。新六兵基準 Uniform；盾衛兵用 Max、path_base_cost 0、road_traffic_weight −1 跟著同波人群，不使用威脅尋路；血法師與爆破手不追友。飛翼獸對所有地面交通倍率免疫。
- 飛翼獸用 Add：path_base_cost 1、無威脅權重、score_threshold 0.5（門檻 0 會清空候選池）、search_budget 4、Uniform，只留與最短路等長的候選並分流；等長路線很多時只保留有限條，不保證涵蓋全部。路線仍依合法道路選出，但飛行 waypoints 只保留起點、路線經過的路口（三條以上雙向連線的地塊）與終點，在路口之間以 1.2 格高度直線飛行，不沿轉角；流量預覽仍畫在道路上。不被兵營近戰攔截。普通迫擊砲索敵與爆炸都排除 flying；空中打擊解鎖三維球形命中。其他射擊塔與神射手可對空。
- 偵查兵的 TrailAbility 把自己走過的道路格標記到波次結束：RoadTrail 以偵查兵 accent_color、opacity 0.35、寬 0.16 格的半透明純色條（SolidMaterials.transparent，中心方塊＋接口臂互不重疊，轉角不變深）畫在路面上，波次結束時加速立即停止、色條 0.8 秒淡出。站在標記格上的其他地面敵人（排除 flying；標記者自己不吃自己的痕跡，另一隻偵查兵走在前一隻的痕跡上仍會加速，各格記錄標記來源）每幀刷新加速：速度 ×(1+0.25)，離開後持續 0.5 秒，顯示 assets/sprites/effects/agile.png。加速與減速一樣取最強幅度與最長剩餘時間、不疊加，與減速／冰霜相乘。數值都在 TrailAbility 可調。
- 偵查兵用 Min：path_base_cost 0、road_age_weight 1，路線分數就是路上最年輕一格的年齡。TileParameters.road_age 由 route_history 維護：地塊第一次進入 route_cells 時記下波次，與路面黃灰判定同一份資料（RoadEditGuard）；初圖為 0，準備第 N 波的編輯記 N，同波多次提交同齡，重接沿用首次，年齡以目前最新的已接通地塊為 0 起算。
- road_traffic_weight 不為 0 的兵種在同波其他兵種配額確定後才規劃：WaveSpawnSchedule 先分配其他兵種，依其路線逐格統計人數占該批總人數的比例寫入 TileParameters.road_traffic（以 tile 統計，避免平行道路共用路口時無法分辨；多入口加總；只算人數不算出發時間），只讓這些兵種的成本失效後再規劃。跟著人群用 Max 加負權重（最冷清的一格也盡量熱鬧），避開人群用正權重；目前只有盾衛兵使用。驗證在 tests/navigation/road_traffic.gd。
- Min 從分數最低的一批地塊開始，對每格用容量 1 的頂點最大流找經過它的簡單入口至終點路線，排除死路／單接點環；這批都走不通（例如只屬於另一入口）才退回下一批。Max 先求最低可達的最差地塊，再取該上限內的最短路 DAG，每條邊一條代表路線。年齡記在地塊上：正式牌沒有 explicit_road_ports，相鄰道路一定自動連通，新連接一定帶新地塊；只有獨立試驗的複合配置或手動接口配置能在舊地塊間只補接口，這類捷徑不算新路。原生改動需重建並重啟 Godot；目前載入 bin/road_graph.candidates.*。
- 盾衛嘲諷只在符合原攻擊射程／方向／對空條件的候選中比較，依 TauntAbility 的 priority、塔至盾衛距離、enemy_id 決定；全目標交叉火力不受限制。一般射擊、齊射、狩獵及兵營單體攻擊共用優先規則。減傷不修改共享資料，狩獵仍能處決非 boss。
- 血法師每個實例獨立治療時計，治療附近仍活著的受傷友軍（含自己）、不超上限；每幀最多一次脈衝，慢幀不累積爆發。綠色擴散環提供提示。爆破手選最近合法塔、同距以格座標穩定排序；橘色前搖環／連線／技能條完成後施加癱瘓，塔頂顯示閃電，整座塔模型以 0.2 秒變暗 45%、解除後同速恢復（被癱瘓期間該塔使用 solid_color 的網格暫時改用該塔自己的同 shader 材質副本並漸變一般 uniform `dim`，恢復後還原原 material_override；同一 shader 不增加 program。WebGL 不套用 instance uniform，曾導致 Web 上不變暗並出現 WebGL 警告，不要改回）。重疊取最長剩餘時間，不相加；每個來源獨立到期，來源死亡／離場或波次結束立即清除。停止塔普通／遺物攻擊及兵營友軍攻擊，釋放接戰；既有飛行攻擊快照繼續。等級、定義、地塊、道路和行程不變；暫停不走能力時計。
- 下一波兵種圖示保留 hover 兵種／入口篩選，hover 時展開顯示該入口的個體數；點擊圖示不開波、不開啟其他頁面。
- tests/synergy/playground.tscn 是獨立 A–D 可玩驗收：可切換重置場景、套用分流、B 補缺牌、D 按 N 同波新增雙路與切換空中打擊、F9 清波。不要將測試工具或合成波次加到正式 Frontier；詳見 tests/synergy/README.md。

## Routing Sandbox Phase 5：完整長局與平衡證據

- Frontier 五 ACT／十五波，沒有自動新增入口。防線 20，普通漏敵扣 1，攻城巨獸漏敵立即敗北；敗北取消後續排程與場上敵人，不發過波獎勵。勝敗均鎖定建造／交易／開波；結果頁重新開始重載場景、恢復 1x 與未暫停狀態。勝敗都有「回到主畫面」；獲勝且 LevelCatalog 順序中此關之後有已解鎖關卡時另顯示「下一關」，走與選圖相同的 prepare_for_play 載入；通關在顯示結果前保存，才能帶到剛解鎖的關卡。教學通關提示不再自帶返回按鈕。base_health=0 保留舊獨立測試不敗北的語意。
- 初始三張免費塔牌、9 Gold、第一波前可買商店。擊殺 Gold 全為 0；完成波次依序給 9／9／9、11／11／11、12／12／12、14／14／14、15／15／0，共 168。重刷原價 1、設施 3／三波、金幣遺物 20 不變。疊塔不重複收費。
- 塔價依 sentry／ballista／broadside／crossfire／mortar／barracks 為 9／8／8／10／9／8；單發傷害為 12／50／5／4／24，弩砲間隔 1.8 秒、射程前方 5 格、巨箭長 2.0／寬 0.1（2026-11-30 使用者調整，原 30／1.4 秒／4 格／1.0／0.09），兵營每名友軍 6；空艇為六門砲各自 5、攻擊間隔 0.5 秒（2026-11-30 使用者調整，原 8／1 秒，中間曾短暫改為 2 秒）、交叉火力為每 0.4 秒一次的 4（總輸出未重新校準）。除空艇與弩砲外原攻擊間隔、範圍、生命、Lv.3 上限及成長倍率保留。Resource 的 script 必須先於自訂屬性，驗證 Inspector 載入值，不只讀文字。
- 最終一隻攻城巨獸適配舊專案裝甲撞槌模型與雙塔癱瘓：1200 HP、速度 ×0.4、冷卻 8 秒後蓄力 1.2 秒，再癱瘓 3 格內最多兩塔 3 秒。沿目前固定道路，狩獵不處決 boss，減速／冰霜／攔截仍適用。模型已烘焙到本專案；不能引入舊路線、管理器、法術或動態插怪依賴。
- BalanceTrace 預設關閉；實驗明確啟用，shop／relic／spawn 三條 RNG 分離，預覽不消耗出兵亂數。實際遊戲可用 --balance-trace=res://.godot/phase5/play.jsonl 與 --balance-seed=23；--balance-summary 只供概況，完整獨立傷害重算需詳細模式。
- tests/balance 驅動正式戰鬥與交易，保留基準、否決候選、七策略、能力／交通因子對照、敏感度與預留驗證。tools/balance/analyze.py 從 JSONL 獨立重算帳本。原始輸出與壓縮包留在 .godot/phase5，reports/phase5 只放彙整與診斷圖。人類遊玩、Web、release 與效能驗證不可由 Windows 自動測試推論，詳見 docs/balance/phase5_final.md。

## 戰鬥與顯示

- 敵人頭頂狀態維持共用 MultiMeshInstance2D 批次。每次非空 buffer 提交後須 queue_redraw，刷新 canvas 命令的裁切範圍，避免相機平移／縮放後沿用畫面外的舊範圍而漏畫血條、護盾、技能與效果圖示；不可只依賴 MultiMesh.buffer 更新。四邊離屏後移回的實際像素回歸在 tests/enemies/enemy_status.tscn，暫停鏡頭投影另由 pause_navigation 驗證。

- 道路、木橋、塔、端點的非發光零件及正式三兵種共用 `assets/materials/solid_color.tres`，不依顏色／兵種複製材質。顏色烘焙進 COLOR，粗糙度／反光保存在 CUSTOM1；GPU 四肢支點沿用 UV／UV2，擺幅／起伏／側擺／取樣間隔保存在 CUSTOM0，靜態模型 w=0 跳過動畫。相位及移動 blend 仍使用原 MultiMesh custom data，不增加移動階段提交成本。一般道路／木橋各 1 個 surface；有柱道路另保留柱底特殊 surface。雲、柱底漸變／生長、端點發光、透明特效、2D UI 及任意外部匯入模型保留特殊材質。離線轉換只讀取目前本地模型，不重生原型或重設地圖；規格與重建入口見 [材質說明](assets/materials/README.md)。材質共用不保證引擎 program 數或所有載入時間下降，需實測。
- Routing Sandbox 已恢復迫擊砲、弩砲、空艇舷炮、交叉火力與兵營，Sentry 保留現版設定。五塔資料來源與差異見 assets/data/towers/README.md；新版塔生命／威脅預設不是舊版平衡值。catalog 明確列在 card_shop.tscn，維持新版塔種等權洗牌袋；每塔獨立地塊候選，原四種道路變體等權，兵營空道路配置仍需覆蓋既有道路。舊塔 VolleyAttack 保留出生順序優先、精確圓形距離或方向格範圍；迫擊砲改為固定實際落點的拋物線飛行，落地才對當下球形範圍內敵人結算；Phase 5 傷害 24／爆炸半徑 1，交叉火力命中範圍內全體。
- 五塔攻擊呈現（`imported_tower_visual.gd`）：哨塔 AimPivot 俯仰限制在約 -8°～+12° 防止穿模，子彈仍由砲口直線飛向目標。迫擊砲以 Rotor 把除底板外的整組模型轉向目標，砲口仰角取實際拋物線的發射角（水平距離與 4×arc＋高差）；未對準前不發射，砲彈仍不追蹤。弩砲的動畫飛箭一律隱藏，VolleyAttack.heavy_bolt 發射真實飛行巨箭，追蹤原目標、抵達才結算並消失；「powerful_shot」穿透箭維持飛到範圍盡頭。交叉火力 shockwave 沿用迫擊砲落地的衝擊波特效（不含中央核心），一次打擊範圍內全體，不畫逐目標光束；wave_started 起以 300°/s 旋轉，wave_finished／敗北才減速停下。空艇 gun_lines 讓六門砲各自負責前方 3 格直線（半寬 0.5 格），各自計時、各自後座；射程預覽與威脅仍是原 2×3 格，「快速開火」沿用舊的單發路徑。
- 交叉火力的砲管曳光（`crossfire_streams.gd`）是純粒子效果，全場共用一個 MultiMesh、一次 draw call，沿用敵群的 solid_color 實例格式；不建節點、不存單顆狀態，由子彈年齡反推發射時砲管角度與飛行距離，每幀只填一個 packed buffer，上限 512 顆，不參與傷害。
- 兵營部署兩名友軍，駐點為前方道路並防止後續塔覆蓋；接戰只暫停敵人固定行程，不改 route／waypoints、不增加導航障礙。原生命 40、5 秒重生、局部道路移動及敵人反擊由資料與實例分開保存；現有三兵種反擊沿用原 grunt／runner／brute 值，新兵種未設定時傷害為 0。暫停、目標／友軍死亡、塔移除、波次結束與卸載須釋放接戰。舊模型、後座、視覺爆散與射擊音在 Sandbox 自足；不依賴舊專案執行，也不帶回舊法術、Boss 或商店架構。

- 塔的攻擊範圍由 TowerDefinition.attack_area 引用獨立 TowerAttackArea `.tres`，以 anchor 相對 Vector2i 格子清單定義，與卡牌 90 度順時針同步旋轉；空引用才回退到包含邊界的 attack_radius 圓形。預覽、實際索敵與威脅必須共用同一範圍；自訂範圍不受 attack_radius 再裁切，不能讓範圍外較近的敵人搶走目標。威脅相加，鄰塔數仍為八鄰格、不含本格。Sentry 使用 ranges/sentry_forward.tres，實際形狀以目前 offsets 為準，允許直接在 Inspector 修改；局部 -Z 為前方。最初的 3×5 格設計圖僅作為獨立回歸範例，不用來覆寫設計師的資源。威脅評分與實際傷害分開。
- 戰鬥系統在敵人移動後建立共用格子索引；塔查詢覆蓋格，不逐塔掃全圖。瞄準持續平滑更新，對準後才發射；預瞄不擴大實際射程。
- 箭矢追蹤原目標、抵達才扣血；光束立即結算；拋射物飛向固定落點、落地時對範圍內仍在場的敵人結算。發射時快照傷害與效果，塔消失不取消已發射攻擊。
- 護盾先於生命扣除。一般同類 effects 不疊加（Phase 3 冰霜是獨立可堆疊種類），只保存一份「最佳強度＋最長剩餘時間」的合併狀態；新效果時長與既有剩餘時間取最大，不相加。減速取最低速度倍率，即使較弱效果提供較長時間，最強減速也維持到合併時間結束，不退回弱效果；圖示跟隨最強效果。不同效果種類可各自存在。死亡退出波次及顯示；擊殺與抵達分開統計，接戰敵人可反擊兵營友軍。
- 共用 Resource 保存設定，即時血量、位置與冷卻屬於實例；可變攻擊資料需實例獨立。技能條由 SabotageAbility 用於施法前搖；能力計時、施法目標與癱瘓來源屬於每隻敵人自己的技能副本。
- 正式 Soldier／Quickfeet／Heavy 使用專案內 grunt／runner／brute 外觀，各有單一 surface 網格與獨立 MultiMesh，三者共用 `solid_color.gdshader`。Troop 的 GPU Model 引用離線網格與步態 Resource；Quickfeet／Heavy 直接烘焙目前保存的來源場景，不重建原型，保留配色、武器、支點與原 Walk 的 17 個線性插值關鍵影格。Soldier 維持依距離推進、停止回中立；Quickfeet／Heavy 維持依模擬時間推進、停止凍結姿勢，Quickfeet 保留 3 倍播放。正式敵群不建立逐隻模型或 AnimationPlayer；各模型獨立緊密 slot 與容量，全敵群頭頂狀態另有獨立順序，開波依模型合計人口預留。任意匯入模型未提供相符 GPU Model 時仍保留原材質／骨架／動畫。修改來源後需重新烘焙，入口與限制見 `assets/models/enemies/README.md`。視覺避讓使用固定工作量，不改邏輯位置、速度或路線；轉彎時忽略接觸並保留偏移。
- 頭頂血量／護盾／技能／效果採共用 overlay 中的單一 MultiMeshInstance2D，依原繪製順序以共用材質及圖集合批，一次提交可重用 buffer。外觀仍取自可編輯 Appearance；矩形邊框由 shader 保持清晰，其他樣式一次烘焙。敵人清空時清除可見 instance 與圖示快取；暫停移動鏡頭時仍重新投影，不能停在原畫面位置。
- 地塊連接與外觀分開。柱子與木橋保留合法舊配置，固定 seed 與修改順序可重現；不能為外觀變種更改導航或兵種成本。
- 3D 純色材質只允許兩組 StandardMaterial3D 功能旗標，以 SolidMaterials 為準：不透明為頂點色＋emission_enabled（預設黑），半透明為 Alpha＋無光照＋雙面＋頂點色；場景與 .tres 只能改顏色與數值。每多一種組合約多編譯 5–6 個 WebGL program，會造成數秒凍結或拉長載入。材質釋放時若是該組合最後使用者，shader 會刪除，下次重新連結。BurstEmitter 於載入時預放一個次像素特效留在回收池，同時讓半透明組合常駐。舊 model 沒有 set_preview 時，hologram 保留原色，只關陰影，不換材質。
- 地圖先提交，浮起動畫在獨立顯示層處理。只更新差異格，保留未變模型與連續動畫進度；完成後回到靜態合批。
- 雲海與柱底漸變使用 Compatibility 可用的近似，不依賴體積霧或 Forward+。死亡／AOE 特效可編輯且回收，不影響傷害與波次結算。

## UI、命名與素材

- 2026-11-05 [Art Slice F塔種識別色](docs/art_slice_f.md)：暖灰白建築主體保留，只在功能區使用青綠／鋼藍／赭金／磚紅／灰紫／青藍。可重建設定在 assets/data/rendering/tower_color_identity.tres，Variant預設B，A為原暖灰白回退；不改卡牌accent_color。離線build_integrated_towers的--identity僅建立color_identity/b/共享網格，與A只有COLOR不同，沿用solid_color材質與原動畫。正式／Ghost同factory套用，沒有新增遊戲UI。A/B各84放置／旋轉及事件動畫、三組GPU比較、網格資料與重跑hash檢查通過；本輪未測Web／真人辨識。GLB更換時先重建integrated A，再重建B。

- 2026-11-05 [Art Slice E正式接入](docs/art_slice_e.md)：六塔TowerDefinition.visual_model引用assets/models/towers/integrated/的獨立wrapper；TowerBodyVisual依實際body適配，舊model保留不相容形狀fallback與音效。GLB衍生純色網格離線合併，同組六塔共31個mesh instance。imported_tower_visual由真正攻擊／部署事件播放一次性動畫；十字按實際ALL命中方向、空艇按左右舷分開；巨弓拉弦不延遲權威傷害或更改冷卻。新預覽與正式模型同源，保留原色與既有格面紅綠提示。Lv2/3維持數值／標籤，本輪使用相同Lv1幾何。桌面整合／既有回歸已通過；Web匯出受缺失路網WASM阻擋，未通過Web驗收。

- 2026-11-05 [Art Slice D](tools/assets/blender/art_slice_d/model-spec.md) 完成六塔第一版功能配色、10個一次性動畫與Godot資產準備。新資產限於 assets/models/towers/art_slice_d/，含GLB、.import、獨立外觀場景及共用solid_color離線烘焙網格；尚未替換正式模型／TowerDefinition。十字四向與空艇左右舷動畫保持獨立；專屬匯入腳本清除Godot補入的不相關方向固定軌道。正式接入仍需TowerBodyVisual、砲口／瞄準NodePath、事件與冷卻時序、升級／預覽適配，不將巨弓約3秒視覺片段視為新的攻擊間隔。Blender來源與預覽仍在工具側。

- 2026-11-04 [防禦塔家族純建模](tools/assets/blender/tower_family/model-spec.md)：以巨弓C為風格基準完成哨塔、兵營、迫擊砲、十字火力、飛行艇的Blender／Python／GLB及比較圖，均為工具側Art Slice，無動畫或正式接入。實際占格分別1×1、1×1、2×2、2×2、1×2；迫擊砲不同preset的角落錨點不同，未來外觀掛載須依規格調整，不移動邏輯錨點。巨弓未重製；空艇固定支座與Airship分離，六砲位於艇身。仍未完成Godot材質烘焙與TowerBodyVisual掛載。
- 2026-11-04 [Great Ballista 第二輪](tools/assets/blender/great_ballista_round2/model-spec.md) 依使用者指定以C / Detailed驗證兩色與攻擊動態，仍為工具側Blender Art Slice：暖灰白＋少量功能深色，3秒簡單pivot循環；本輪不改正式戰鬥、不強行接入Godot。C作為這次實驗基底不等於已選為正式遊戲模型，後續採用仍依使用者指示。

- 2026-11-03 新增專案 [3D Modeling Skill](.agents/skills/bwar-modeling/SKILL.md)：後續 Blender MCP 建築製作先讀該 Skill；美術以「遠看迷宮、中看戰術符號、近看微縮結構」、單主色與功能幾何為準，沿用格子、朝向、TowerBodyVisual 與純色材質契約。Blender 原始檔／Python 存於 tools/assets/blender/，正式接入的 GLB 存於 assets/models/ 對應分類，Godot 外觀以 .tscn 包裝。Skill 初建當次僅文件；2026-11-04 的 [Great Ballista A/B/C](tools/assets/blender/great_ballista_slice/model-spec.md) 為獨立 Art Slice，GLB 暫存在工具側 exports/，沒有接入 Godot；三版只是細節密度實驗，尚未選定正式版本。

- 保持畫面簡潔：透明頂部時間線、金幣、倍速與暫停；商店直接展開在遊戲畫面，不加全畫面遮罩。一般遊戲不常駐顯示除錯統計；tooltip 僅用於已明確定義的快捷鍵、兵種名稱與持有遺物說明。
- 手牌與商店共用鏡像弧形排版；hover 上提 6 原始 px，手牌選中時上提 24 原始 px（Hand 的 Selected Lift），選中／hover／還原從當前位置平滑過渡，選取切換預設 0.22 實際秒（Selection Seconds）。選中卡面以 ±0.6°、3.6 秒週期緩慢搖動，取消選中在 0.22 秒內淡出搖動；參數在 card_view.tscn 的 Selection Motion。搖動只作用於 Visuals 子節點，外層 Button 命中區穩定，不放大或置頂；上提的命中延伸跟隨實際上提動畫，保留原下緣位置。
- 時間線由關卡資料生成；常駐展開全部 ACT、波次及遺物節點，已移除緊湊／收合狀態，hover 只顯示節點提示。只顯示目前 ACT 的標題，其他 ACT 不顯示名稱。遺物菱形完全不透明，像探針頭一樣插在所屬 ACT 結束的分隔線上方，分隔線即針身；整根 hover 顯示遺物提示。ACT 最後一波用分隔線，進度從左至右裁切填色，戰鬥停在當波節點。
- 每個入口的開波提示在準備期常駐顯示：上方水平置中的「開始下一波」／「Start next wave」，下方將該入口實際出發的兵種圖示由左至右排列。點上方文字開始整波；每個圖示有獨立邊框，平時只顯示圖示，hover 時以 0.15 秒向旁展開為「圖示 ×數量」，離開收回。圖示點擊不開波、不開啟其他頁面。標題／空白 hover 限於該入口全部，圖示 hover 再限縮至該兵種；離開整組提示恢復全體，暫停／失焦／離窗清除 hover。固定螢幕尺寸隨入口投影定位，不因鏡頭縮放或 hover 放大；部分出界由視窗裁切，完全離畫面才隱藏。
- 整個開波標題與橫排圖示包在先前淡色底、青灰描邊、切角及下方置中尖角的對話框內，準備期常駐顯示；不使用菱形驚嘆號或垂直兵種列表。對話框左右內距 12px、上下內距 8px、尖角高 8px，依內容調整寬度。標題 16px，下方圖示框 34×34px、圖示 24×24px、框間距 6px，橫排整組置中；只有當前 hover 的框顯示 14px 數量。數量依入口跨群組加總，不顯示全波總量；零配額入口顯示 ×0。超過 480px 的橫排可水平捲動，保持單列。
- F1 顯示當波各兵種實際完整行程與目前入口圖的全部 vertex，節點以深色圓點及 V 編號標示，編號對應 graph.nodes 的 id；準備期用同配額預覽。節點隨 graph_changed 更新，不改動已固定的當波行程；關閉 F1 一併隱藏節點。F2 顯示威脅及地塊資料。預設關閉、各自切換，F3 已移除。
- Routing Sandbox 第一階段：正式關卡準備期在每個起點上方顯示置中的開波標題與橫排兵種圖示，hover 圖示時才展開該入口跨群組加總數量。預設預測全體；hover 標題／空白時限於該入口，圖示再限縮該兵種，離開整組提示恢復所有入口。動畫相位取自篩選後的完整配額行程：保留每條有向邊及實際轉彎的所有抵達步數，不再以區段聯集的 BFS 首次抵達時間代替，長短支路匯流與環路重訪均須接續至終點。相同行程及相同抵達間距去重，最近相位查表只在資料失效或首次使用篩選時建立，shader 固定工作量查詢，不逐行程迭代或增加敵人移動成本。道路中心線統計現有 WaveSpawnSchedule 不洗牌排程的完整配額行程，按兵種／入口／有向格子區段累加，不修改搜尋或消耗出發 RNG；資料失效才重算，hover 不重算排程。中心線以共用 mesh／shader 顯示相對流量，流量越高筆觸越粗、越清楚；進出流量不同時，線寬及透明度在轉彎／直行接點平滑銜接，不以整段較小流量造成突然變寬；雙向路段重疊於道路中央，仍分別保存有向流量與動畫相位；直段筆直，所有實際 90 度轉向（包含匯流／分岔）皆為局部圓角，只有一小段前後漸淡的米白筆觸沿路滑行，移除永久底線，筆觸顏色及長度可調；接點以實際轉向的相位及中央圓弧接合，內部使用互補裁切且不畫圓頭端帽，只有完整行程起終點保留圓頭；每個四分之一圓弧由一個解析 primitive 表示；單格 primitive 上限為 48，涵蓋四向轉向及起終點，仍只繪製一份格子 quad。岔路以線形聯集一次計算透明度，不因重合加深，不使用箭頭、虛線或發光；開場等待、戰鬥、ACT 選入口、暫停及完成時隱藏。F1／F2 開啟時暫時隱藏玩家中心線，原除錯用途不變。
- 塔名與地塊前綴分開保存翻譯 key，完整卡名依語言組合；支援英文及繁體中文，缺少語言時回退 zh_TW。不要硬存完整卡名。
- 卡面、價格、端點、時間線及特效的共用範本放各功能 `components/`；外觀優先由可編輯場景／資源提供。詳細字級、動畫與素材規格見系統文件與各目錄 README。
- `@tool` 卡面接收 Resource.changed 時，編輯器更新需合併延後並確認必要子節點已完成重建；離場實例忽略通知。卡面相容已開啟場景的舊根節點 artwork 與新版 Visuals，不為熱更新直接修改編輯中的場景樹。
- 波次編輯器的 tool 腳本熱重載不代表既有 dock 的節點樹已更新。缺少 ACT／波次控制項時，從目前保存的場景重建該 dock 的子介面，保留根節點、關卡 Resource、選取、待切換資料、dirty 簽章及 Undo／Redo 目標；重新登記 unique owner 並連接新控制項，離場通知不存取 UI。舊 `enemy_walk.gdshader` 路徑只作編輯器分頁相容入口，與正式 solid_color shader 共用同一份 include 實作，不新增執行期材質。
- 共用常數使用 `class_name XxxConstants`、`extends RefCounted` 及大寫 const，不為常數建立 Autoload 或逐實例 Resource。場景 export 覆寫優先於預設。
- 原型素材透過離線工具產生；遊戲不能依賴另一專案路徑。重建素材前檢查手動修改，更新 tile library 不等於重設地圖；`--demo` 會覆寫示範地形。

## Construction Prototype：獨立建造實驗

- `tests/construction/playground.tscn` 用 F6 執行，A 舊版即時、B 複合即時、C 複合批次；切換重開。F5 Frontier 維持原規則／候選／數值。六張卡、60 Gold、B 補缺牌、換形與無敗北都是明示測試補助，六波混兵仍走原商店、手動開波及戰鬥。
- 沿用 BuildCard／TilePreset；複合配置新增穩定 ID、完整占格、塔偏移、允許旋轉與逐格四向接口。五模板在 `assets/data/construction/presets/`；空接口字典保留舊相鄰規則。道路同格合併允許接口，不同相鄰格只有雙向同意才連通；外觀和導航共用最終 layout。此版占格只含道路與塔基座，不支持額外裝飾地形。
- ConstructionBatch 只保存手牌索引／引用及草稿幾何；可選、移、轉、排序、撤銷。中間可以斷路，不能非法重疊；預擺不耗牌、不改地形、歷史或 RNG。確認與開波前重驗完整聯集、所有入口及原 WaveSpawnSchedule，失敗維持可編輯狀態，成功同步提交並一次耗牌；無草稿亦可開波。同種牌升級已建塔不新增道路，草稿塔需先確認才可升級。交通設施仍單獨即時放置，有草稿先處理草稿。
- 預擺排程使用隔離的原生圖、成本與歷史副本，流量標示為預測；正式敵軍維持固定行程。一次確認只記錄最終拓樸，同波誕生規則與 Scout／Winged 硬性選路保留。失敗開波恢復原商品，不重抽或給獎勵。
- 幾何獎勵僅 B／C 安裝管理器後啟用：弩砲前方連續 5 道路格延伸前緣射程 1 格；交叉火力 2 格內有真實度數 ≥3 的路口，傷害加成 +10%。以雙向接口計算、每塔不重複疊加、幾何失效撤回，保留升級／遺物並共用預覽／射程／威脅。不改共用 TowerDefinition。
- 詳細限制、九組 A／B／C 對照與當次證據見 [construction_prototype](docs/construction_prototype.md)。較大路網不代表獨立防守區；兩 L 反向即時放置亦可完成，批次的已驗證收益是順序容錯。已做 Windows 邏輯／真渲染輸入與相關回歸，真人、Web、release、效能及完整十五波未重測，停在人工接受前，不自行整合 main。

## Tower Tile Editor：獨立多格塔編輯與即時測試

- （2026-11-24 取代）路肩根部的路面內側不再烘焙接觸暗部，坡面改為每 quad 平色的色塊；路面整片同色，邊界只靠斜面的色塊明暗。tests/road_refinement/bank_contact.tscn 改為驗證兩個相反視角下路肩旁路面與路中央亮度一致。原本「0.06格寬、0.46強度漸淡接觸暗部」的規則已停用。

- 2026-11-03 後續視覺修正：道路行走面Y=0.025（2026-11-24 由0抬高，等於敵人／塔 GROUND_OFFSET）、路肩Y=0.065，外界0.028格斜面形成較淺凹槽；塔／石地基礎與路面同為0.025（GROUND_HEIGHT），島緣唇邊下斜量相對地基計算，避免凹角露縫。開放木橋與實心鄰格分開計算邊界，橋頭接合面在同一網格內，側面已有地面則使用連續石路，正常鏤空保留。WideRoadFlow依完整雙向道路臂及共用交會區，把原完整行程投影到寬路中央，反向及所有到達相位獨立，換道保留原時間作停留，候選預覽傳原proposal.snapshot；不改導航、戰鬥、模型或數值。十案例、四向橋頭／凹角、GPU像素及真實三兵種配額驗證見 [道路修正](docs/road_visual_and_placement_refinement.md)。


- 2026-11-03 道路修正：TileVisuals 以獨立顯示 MeshLibrary 繪製同層雙向接口的連續路面，四格角落只在四邊皆連通時補滿；外側倒角、柱子／合法窄木橋與浮起動畫保留，塔體方向沒有出口。塔下逐格重複木板與兵營補塊已移除，原武器基座保留並貼地。RoadEditGuard 的 block-cut 聯集新增 route_cells 作結構性灰化，僅基地至啟用入口的完整 simple paths 有效，不以候選池／配額判色；死路新增即使不重建導航亦刷新。詳細規則、人工場景、Windows native重建與本輪測試見 [道路與放置修正](docs/road_visual_and_placement_refinement.md)。本輪依新任務明確不 commit／merge／push；之前 Git 授權只屬已完成的上一輪。

- 2026-10-26：內建可獨立排除測試資格／隱藏清單，均保存於 catalog；具名組合保存塔種＋配置 ID 白名單、內建排除選項與目前選擇，不複製幾何或權重。只有成員可實際抽取、補牌、放置及用作升級卡；TowerMap 提交亦驗證，空池不能回退內建。切換／套用組合或改變內建參與會重開獨立測試關卡，清除上一組塔、手牌及商品；編輯器內操作於返回時重開。交通設施保留獨立原池。新配置須明確勾入既有組合。
- 2026-11-03：五塔正式採用原「基礎版」二十份 preset，加既有兵營一份；catalog 組合以 variant_group=base 標記，TowerDefinition.preset_group=base 的抽牌讀同一組合的成員與最新權重，切換獨立測試組合不改正式來源。新外觀依 footprint 組裝完整弩架／船身／砲座，Lv1–3 切換組件，不再用額外一格高方塊填塔身；哨塔 Lv4 以上保持 Lv3 外觀。全部占格仍屬同一座塔。詳見 [塔體與預覽](docs/tower_visuals_and_preview.md)。

- 入口為 `tests/tower_tile_editor/editor.tscn`／`playground.tscn`，是 Godot 獨立可執行 Scene，不是 Editor Dock。準備期開啟編輯器會凍結世界並隔離關卡輸入，關閉時還原；不可讓鏡頭攔截繪圖拖曳。一次一張、合法即提交，不安裝批次控制或幾何加成；舊 Construction Playground 繼續獨立保留。
- TilePreset 的非空 `tower_footprint` 以放置原點保存完整塔體，覆蓋該卡的 TowerDefinition footprint；空值保留舊規則。同一 TowerDefinition 可配多種連通形狀，不複製塔種／戰鬥設定。塔錨點須在塔體內，`facing_steps` 與地塊旋轉疊加；`default_rotation` 須在 allowed_rotations。model_offset 是塔自身朝向下的視覺位移。新多格迫擊砲／十字火力以整體塔體中心作攻擊原點與圓形範圍，側舷砲雙側各 2×3 隨朝向旋轉，弩砲以最長縱列的前緣作射線方向；實例、預覽與威脅共用 TowerBodyGeometry，位移不改幾何中心。自訂兵營 home_offset 也以放置原點保存，須在可通行路網，不能在塔體內。
- 一次放置只建立一座 DefenseTower。occupied 的每個格子回查同一實例；升級任何占格不新增地形，死亡清理全部占位。實例與已取得卡牌保留配置快照，新存檔不能改寫既有占位／行程。
- 編輯器支援拖畫、原點／錨點、接口、旋轉檢視、Undo／Redo、存取、複製、改名、預設及權重。manual_ports 可明確保存零道路的手動模式；內部接口須雙向一致，未使用的向外接口保留但不當作有效路線。
- 自建 `.tres` 與 catalog.tres 存於 `assets/data/tower_tiles/user/`，首次儲存才建立。內建檔不覆寫；複製新 ID，改名保留 ID。刪除是經確認的候選封存，保留原資源以保護引用。候選權重立即套用獨立 Playground 真正的商店抽取；預設僅控制選單，不調整權重。基礎版成員亦正式接入 Frontier 候選，六塔傷害／攻速／價格／升級曲線保留。
- Playground 明示 60 Gold、免費補牌／重抽、空手牌、無敗北、六波手動混兵；同塔不同配置可並存。只在預覽改變時計算隔離的未提交完整排程，不能改路線歷史或消耗 RNG；取消、非法位置、暫停／開波時恢復正式預測或隱藏。金色新增道路、淡青合併道路、青色塔體、橙紅被阻擋道路須與最後一份完整候選一致。
- 使用、驗證與限制見 [tower_tile_editor](docs/tower_tile_editor.md)。Windows 直接 runtime 已驗證，Editor 的 SAC DLL 封鎖仍屬已知環境限制；未修改系統安全設定。待人工驗收，未 commit／merge／push，也未執行 Web／release／效能／Frontier 全長局驗收。

## 維護、建置與驗證

- Web 測試匯出在獨立副本中修改設定。五塔原型轉換產生待比對的候選檔。批次回歸以程序退出碼與逐案報告一起表示結果。

- 結構責任見 [architectures](docs/architectures.md)。依功能放置腳本、場景、測試及報告；詳細索引保留在各目錄，不塞入架構導覽。
- `scripts/` 的功能根目錄保留主要協調器；關卡／卡牌 Resource 型別放各自 `definitions/`，出生排程與敵群放 `enemies/spawning/`，地形端點放 `map/terrain/`，地塊資料集合放 `map/tile/`，候選與配額放 `navigation/routes/`。敵人的螢幕 UI 使用 `presentation/`，3D 模型與避讓使用 `rendering/`；小型功能保留平面結構。目錄與協作細節見架構文件的 scripts 章節。
- 搬移腳本保留 `.gd.uid`，搬移場景保留 UID；同步修正場景、資源、外掛、測試、工具及文件引用，不能只靠舊 UID 兜底。
- 工具搬移要檢查根目錄推導、C++ include 與動態報告路徑；測試／工具變更要檢查匯出排除設定。
- `native/godot-cpp/` 是固定版本依賴，不當成遊戲內容修改。建置輸出為 `bin/road_graph.candidates.*`，擴充不可熱重載，更新後重啟 Godot。版本與命令見 [native/README.md](native/README.md)。
- Web 使用對應版本、支援 GDExtension 的匯出樣板與 wasm，維持單執行緒及 Extensions Support。本機隔離伺服器沿用 COOP／COEP。單執行緒 itch.io 發行包另外在無隔離標頭的跨站 iframe 驗證。
- 依變更執行相關回歸；純資料／排程可 headless，滑鼠、像素與動畫檢查需實際渲染，波次編輯器需實際 editor。命令見 [tests/README.md](tests/README.md)。
- 功能回歸依系統分類保留；一次性壓測、重複純預覽與歷史原始輸出已清除。測試 JSON／截圖使用 `tests/fixtures/test_artifacts.gd` 寫入 `.godot/test-results/<功能>/`，log 與其他暫存也放 `.godot/`；不重新累積到 `reports/`。需要長期保存的結論才整理成精簡摘要。不可將歷史通過結果當成本次執行，未跑的檢查需明說。
- 只修改文件時檢查文件分工、連結與描述一致性，不必為此重跑整套遊戲測試。新決策同步寫入本文件，並更新受影響的詳細說明。

## 效能測試共識

- `experiment/optimize_graph` 合併 main、尚未合併 outer_game_ui 時的歷史量測見 [2026-10-24 Windows／Web](reports/merged_graph_performance_2026-10-24.md)：32×32／801 道路格／16 塔／256 混兵，各三輪、每輪首次與再次開波。Windows RTX 的兩波平均約 12.29／12.27 ms，Web AMD 約 20.86／20.28 ms；冷建池約 33.62／37.39 ms。Web 首次出兵至首個繪製幀約 4.87 s，再次約 0.13 s，該次版本無顯示預熱。這是獨立試驗場的現況，未做版本 A/B，未量測準備期中心線；不同 GPU／建置與歷史版本不能直接相減。Web 原生擴充須重建至包含批次候選 API 的版本，不可沿用其他分支的舊 wasm。

- `experiment/optimize_graph` 已整合 `feat/outer_game_ui`：保留 C++ 去環、候選建池、批次配額與共用移動資料；顯示預熱僅由 DisplayWarmup／Boot／ScreenTransition 與 LevelSession 準備契約處理，不恢復舊 EnemyWave 自動預熱或 LoadingOverlay。正式入口先預熱再進主選單，直接執行試驗場則不經啟動預熱。

- 完整行程相位修正（接點裁切前版本）的 Web 對照見 [2026-10-24 流量亮段](reports/road_flow_continuity_2026-10-24.md)：25×21、255 道路格、雙入口、256 人下一波配額，量測準備期預覽而非 256 名存活敵人。相位表使用 RGBA8 雙 16-bit 距離，避免 Web 浮點紋理讀回截斷；Windows／Web 均保留應亮起與應透明的像素驗證。平均／P99 與同步重建成本分開記錄，不據此宣稱戰鬥或載入效能改善。
- 不透明純色模型共用材質的 Web 對照見 [2026-10-23 共用材質](reports/shared_material_2026-10-23.md)，原始資料在 `.godot/test-results/rendering/shared_material/`。AMD／Edge、新舊交錯各三輪、809 格／256 混兵，啟動中位數 31.68→20.11 s，啟動 shader stage 編譯提交 130→110；首／次波平均 17.08→15.67／18.60→16.06 ms，P99 幾乎不變，首次仍約 0.29 s 尖峰，選圖至關卡 2.01→2.24 s。此為材質共用與道路 surface 合併的合計效果，不宣稱所有載入階段或硬體全面改善。

- 三種兵各自 MultiMesh／共用 GPU 動畫的本次 Web 對照見 [2026-10-23 GPU 混兵](reports/enemy_gpu_batches_2026-10-23.md)，原始樣本在 `.godot/test-results/enemies/gpu_batches/`。本次為 809 道路格的 32×32 合成地形，與舊 801 格配方不同。三輪中位數第一／二波穩態平均 22.39→18.00／21.93→18.83 ms；載入未縮短，首次既有非敵人 program 尖峰仍存在，且保留一輪明顯變慢的結果，不能宣稱全面改善或尖峰已消失。

- 主選單前共用顯示預熱見 [2026-10-23 啟動預熱](reports/startup_warmup_2026-10-23.md)，原始資料 `.godot/test-results/menus/startup_web/`。正常 Frontier 四名 Soldier，舊選圖後預熱對照一輪、新啟動預熱兩輪；進關卡約 11.56 秒改為 1.65–2.22 秒，首次出兵兩種流程均無秒級停頓。新流程到主選單約 31.61–34.24 秒，包含 Godot／WASM 與選單自身首次繪製，不宣稱總啟動或 FPS 改善；未重跑 256 人負載。

- 正式 Frontier 的載入分項診斷補在 [2026-10-23 載入整合](reports/loading_transition_2026-10-23.md)，原始資料 `.godot/test-results/menus/normal_loading/`。預熱每兵種僅一個代表，包含全部 ACT 的兵種；不可把合成 256 人負載的 8–9 秒當正常關卡基準，或把全兵種預熱時間直接與第一波 Soldier 出場停頓相比。該次控制樣本有異常長幀而未用於改善幅度比較。
- 同報告的 WebGL 呼叫補測已定位首次顯示的秒級阻塞：Soldier／Quickfeet 材質的一般與 USE_INSTANCING 程式共四次 LINK_STATUS 等待約 8.95 秒，全部 program 查詢約 9.79 秒；原始資料 `.godot/test-results/menus/webgl_diagnosis/`。這是特定 Edge／AMD 的單次編譯／連結路徑證據，未細分 ANGLE 與驅動，不宣稱模型本身必須預熱固定秒數。

- 選單轉場的顯示預熱整合及相同 Web 負載複測見 [2026-10-23 載入整合](reports/loading_transition_2026-10-23.md)，原始資料在 `.godot/test-results/menus/loading_256/`。預熱將一次性成本移至等待，仍有約 0.33–0.50 秒遊戲尖峰；不把少量樣本的穩態平均差異宣稱為 FPS 改善。

- `feat/outer_game_ui` 從真實主選單、選圖與本局設定進入正式 level 的 32×32／256 混兵 Web 結果見 [2026-10-23 選單路徑量測](reports/menu_performance_2026-10-23.md)，原始樣本在 `.godot/test-results/menus/mixed_256/`。此分支該次尚無 reduced_graph 的候選優化及敵人預熱，不能把跨分支差異歸因於選單；該次一次性工具用完清除，只保留摘要及原始資料。

- 已完成的一次性極端負載、狀態 A/B 與複雜路網 256 混兵場景及專用 benchmark 工具已清除，仍有價值的數字見 [2026-10-20 歷史摘要](reports/performance_2026-10-20.md)。該摘要不是目前版本的執行證據，也不再提供已移除的重現入口。
- 未來量測使用合成地形與獨立實例，不改正式關卡或數值；同時記錄平均、P95／P99、一次性規劃／生成停頓及當次原始樣本。headless Windows 不用來推估渲染幀率，Web 的 rAF 上限、實際 GPU 及建置模式需明列。
- benchmark 程式、舊版對照副本與功能回歸中夾帶的重複計時迴圈已移除；保留功能斷言及必要的工作量上限驗證。新的一次性量測工具用完即清除，只保留當次原始資料與精簡結論。
- 使用者要求保留可操作的 `tests/enemies/mixed_256.tscn` 重現相同負載，屬於獨立手動試驗場，不含自動計時／採樣。手動開波、清場重開以保留已載入資源，及重新載入場景均不更動正式關卡；對應 Web 測試匯出可保留供使用者操作，操作與匯出見 tests/README.md。
- Web 的 32×32／256 混兵量測見 [2026-10-22 Web 摘要](reports/web_performance_2026-10-22.md)，原始資料在 `.godot/test-results/navigation/web_current_256/`。場外視窗曾停止推進，正式數字改用可見視窗；固定模擬 delta 不代表實際 FPS 上限。冷啟動／首次生成須與暖機後幀時間分開記錄。
- 遠景必須確認相機 near／far 與實際地形／模型均在取景內，不能只看頭頂 overlay 的可見座標。
- 2026-10-20 歷史量測記錄 Godot 使用 RTX 3050、Edge 使用 AMD 內顯；2026-10-23 本次 Windows 渲染 log 為 RTX 4060 Laptop。每次比較以當次 log 確認實際 GPU，不沿用舊機器描述；可透過瀏覽器啟動參數作獨顯對照，不修改系統設定。
- 狀態已採單一 2D MultiMesh；投影、buffer 填寫與模型更新仍有 CPU 成本，不能從節點數推論所有成本已消失。大型多入口規劃仍有同步停頓；不據短測宣稱通用敵人上限或長時間無記憶體洩漏。

- 去環的 32×32 合成地形、256 混兵與 16 塔量測見 [2026-10-22 摘要](reports/loop_erasure_2026-10-22.md)；當次原始樣本位於 `.godot/test-results/navigation/loop_erasure_256/`，不能將該短測推論成通用敵人上限。候選池去環增加一次性建池工作，移動階段不執行去環。

- 摘要延後、批次配額與波次內共用世界座標的後續 A/B 見 [2026-10-22 摘要](reports/route_batch_2026-10-22.md)。該次冷建池與排程中位數下降，但實際渲染未測得穩態 FPS 或整批模型生成改善；勿把 headless CPU 排程收益等同於渲染收益。

- 候選運算移至 C++ 的對照見 [2026-10-22 摘要](reports/native_candidates_2026-10-22.md)：本輪冷建池中位數降低約 62%，完整路線與配額一致；排程與實際渲染未測得改善，渲染尾端較高，勿把建池收益宣稱為每幀收益。

- 後續 [P99 判因](reports/p99_investigation_2026-10-22.md) 確認測試期間 CPU 有效執行速度波動，沒有發現候選 C++ 搬移增加每幀工作。比較尾端時固定模擬步數並核對戰況／工作計數，以直接逐幀探針分段；Performance.TIME_PROCESS／TIME_PHYSICS_PROCESS 是定期更新監視值，不當作每一幀的分段時間。保留慢樣本，同時記錄 CPU 校準或硬體效能計數，不能因三輪 P99 不同便推論演算法回退。

## 交接與後續範圍

- 交接快照與啟動檢查集中在 docs/HANDOFF.md；文件修正不代表功能變更。測試須區分本次 PASS、歷史 PASS 未重跑、FAIL 與 NOT RUN，不能沿用舊報告當新證據。
- 目前仍是 Routing Sandbox，尚未整合到正式專案／main。Phase 5 已依後續明確指令實作五 ACT、經濟、Boss 與量測；平衡是第一輪候選，不是人類樂趣或正式發布驗收。特殊事件不在本次範圍。
- Phase 1–4 的 Offboarding 原為文件與非破壞性驗證；本次使用者另授權 Phase 5 實作與平衡工作，現停在人工接受。2026-11-03 使用者已授權完成 origin/main 合併、Merge Commit 與 stash apply；恢復的本地修改保持未提交，保留 stash、不 push，不修改正式或舊專案。後續工作依新的使用者指令界定範圍。

- 2026-11-03 後續使用者要求「git更新並push到遠端」，授權提交目前相依的施工／塔牌編輯器／基礎版資源與20＋1更新，並正常推送 origin/experiment/routing-sandbox；先前未提交／不 push 註記屬於授權前歷史。仍不修改 main worktree，不進行 merge／rebase／reset／clean 或強制推送。

## UI Slice A：Combat HUD 與 Enemy Codex（2026-11-06）

- 遺物收藏入口改為實際持有的圖示列，重複遺物共用圖示與數量；hover 顯示名稱／效果，點擊開詳情。空持有不顯示空槽；獎勵／效果／RNG 不變。
- 取代 Phase 4 的常駐敵軍情報入口與準備期發現：只接 EnemyWave.enemy_spawned，按 Troop.troop_name 每局第一次實際出生記遭遇並排未讀通知，不暫停、不搶焦點。已遭遇與已閱讀分開；點通知後才暫停，直接開啟進度頁並選中第一隻新敵人，所有未讀一次標為已讀；關閉後回到暫停選單。每局只通知一次，跨局只保存圖鑑解鎖。
- 暫停選單的敵軍圖鑑已併入進度頁；EnemyIntelligence 只保留出生後的未讀計數，不再有自己的詳情面板；未解鎖敵人在進度頁顯示問號。詳細頁共用實際模型的獨立靜態 SubViewport、Resource HP、在地化類型與玩家語言的路線描述，不展示 Softmax／內部權重。
- LevelHUD.begin_inspection/end_inspection 為單一詳情頁的暫停擁有權，沿用收牌與遮罩，鎖住鏡頭並保存原 HUD／外部暫停、倍速及焦點，拒絕詳情頁重疊。共用 inspection_panel 只管輸入焦點／Esc，不管理戰鬥。
- LevelProgress 沿用 user://level_completion.cfg 的 v1 progress 格式，另存 codex.encountered（PackedStringArray）；舊檔缺少 codex 時為空，儲存保留通關及其他 section。不保存當局通知、血量或進度。細節／測試見 docs/ui_slice_a.md。

- 2026-11-06 UI Slice A 頂列追修：防線改盾牌＋目前數值，與金幣／遺物／時間線／通知／速度及暫停同高；整列依可見項目置中，項目間距16px，空遺物／無通知不留固定槽。防線、金幣、操作與時間線波次／遺物節點均有淡紙色 hover 資訊；遺物標記依 ACT 及 reward_final_act 產生，正式四個，沒有第五件。見 docs/ui_slice_a.md。RunStatus 的防線／Boss 資訊位於 CanvasLayer 5，低於 LevelHUD（6）的暫停白色遮罩，暫停時與金幣、時間線一起淡化；勝敗結果面板放在子 ResultLayer（8），維持最上層。
