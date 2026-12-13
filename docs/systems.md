# 遊戲系統與實作說明

## 精銳與支援敵人第一版

五種新兵種及鼠群移速、號角脈衝／鐵籠召喚的完整規則與測試見 [精銳敵人](elite_enemies.md)。資料在 assets/data/troops/；EnemyWave 擁有召喚實體與存活計數，Ability 只管施法時鐘，Renderer 只管手勢。加速分來源到期、取最大值；召喚鼠逐隻加入原路剩餘段，最多每收藏家 10 隻／全場 30 隻，不產生擊殺金幣。新模型來源及可重建規格見 tools/assets/blender/elite_enemies/model-spec.md。

放置失敗提示（2026-11-29）：`CardPlacement._rejected_placement` 接收本次 TowerMap 或建造控制器回傳的真實原因，點放及拖放共用 `placement_notice.gd` 的單一 Label，在落點附近顯示約 2.6 實際秒，末段淡出；重複失敗替換原文字，不疊加節點。文字限制在視窗內、mouse_filter=IGNORE；成功、換牌、取消、暫停、開店及開波會清除。主要原因以 `placement.reason.*` 中英詞條呈現，包括不能堵住唯一道路、兵營需既有道路地塊及合法駐點、建築重疊、基地／入口占用等；未映射原因保留驗證器原文，不隱藏具體原因。不會在單純 hover 預覽時跳提示。

出生點重疊規則：`TowerMap.card_ground` 現在會從卡牌附帶地塊裁掉 `PortalMap.terminal_cells().slice(1)` 中所有出生點，前提是該格不屬於塔本體。預覽、construction_plan 及 commit_construction 同用裁切結果，該格也不寫入卡牌指定端口；原入口在上方保持可見，道路連接仍由 ConstructionLayout 驗證，所有入口必須可達基地。塔本體／兵營駐點仍禁止占用出生點，基地中心及九格保留限制不變。`tests/cards/placement_feedback.tscn` 43 checks 通過，包含兩個正式入口、三類失敗原因、失敗不耗牌、成功清除、提示到期及入口覆蓋／路網守衛；`card_drag_placement.tscn` failures=0。日誌為 `.godot/test-results/cards/base-coins/placement-feedback-console.log`、`drag-feedback-console.log`。

另執行 `tests/cards/cards.tscn`：放置／旋轉／原子提交相關斷言未報失敗，但卡面兩項失敗為「Tower color edit did not update the whole card」「Default artwork fallback failed」。`verify_card_ui` 仍期待原始 accent_color 外框與 default_frame/default_background；未改動的 CardView `_refresh` 對手牌使用低飽和半透明框與 DeploymentFrame/DeploymentBackground。保留測試及失敗結果於 `cards-entrance-console.log`，未為本輪改寫舊預期。部分 headless 行程另有 ObjectDB／resources 退出清理警告，不宣稱零警告。

火把節奏（2026-11-29）：`road_lamps.gd` 的燈光明暗與火尖擺動、`imported_tower_visual.gd` 的火把明暗循環均設 `Tween.set_speed_scale(0.4)`。完整週期變為原先 2.5 倍，道路燈光約 0.95–1.35 秒、防禦塔燈光約 1.35–1.85 秒；原亮度幅度、隨機錯相與光照範圍維持。敵人攜帶的火把目前沒有明暗循環，不新增動畫。

## 地塊落地的封閉網格（2026-11-29）

缺面原因：RoadSurface 的靜止石質網格會省略與相鄰地塊接觸的側面，而且不建立底面；TileVisuals 原本把這種網格直接拿來做錯開落地，地塊離開鄰居高度時便露出缺口。現在 `RoadSurface.item(..., enclosed=true)` 產生並快取封閉版本，保留同樣頂面／相接尺寸，補四側及底面並使用向外繞向；不改材質剔面模式。靜止網格仍維持原本剔面策略。

TileVisuals 的移動網格使用封閉版本，相鄰靜止地塊也暫時換為封閉版本，避免新地塊尚未落下時露出靜止鄰居的內部。開始／替換／移除動畫工作時只刷新四個鄰格；全部落定後恢復原 MeshLibrary 項目及 GridMap 批次。沒有逐幀建網格，沒有新增逐面節點，不改地形邏輯、道路、支柱生長或落地時間。木橋保留原有木板／橋下開口，不用實心方塊填滿正常橋形。Boss 空地原本使用完整石塊網格，未改生成方式，亦納入封閉驗證。

headless 回歸 `tests/maps/tile_animation.tscn` PASS、`tests/enemies/boss_arrival.tscn` failures=[]。`tests/maps/tile_enclosure.gd` 對實際三角形從四側、上、下發射射線，要求命中外向面，涵蓋四種路面／基礎形狀及五種鄰接遮罩；也驗證舊剔面網格確實無法通過，防止假通過。正式動畫驗證快速相鄰修改、先落地的鄰居仍封閉、最後落地恢復批次，以及開場及 Boss 空地。日誌在 `.godot/test-results/cards/base-coins/tile-enclosure-console.log`、`boss-enclosure-console.log`；退出有 ObjectDB／resources 清理警告，GPU 外觀未驗收。

## 基地占地與硬幣升級（2026-11-29）

`scenes/maps/components/goal_point.tscn` 的基地 Visual 三倍縮放保留 3×3 底座；`assets/models/endpoints/goal.tscn` 將上方建築分組為 Body，goal_point 再將 Body 縮至 0.8 並上移 0.038（Visual 局部座標），保持建築底部對齊石台。`TerrainEndpoint.footprint_width=3` 以中心格向外各一格保留九格。這是建造保留區：一般塔體、預擺塔體、兵營駐點、特殊地塊及交通設施不能占用；道路接入及敵人抵達仍沿用原中心終點，九格不加入 native 導航的 blocked cells，也不改寫既有關卡路網。

準備期點基地由 `CardShop.open_shop()` 同時開啟四商品＋刷新牌；啟用指揮官且沒有教學購買限制時也顯示 `BaseUpgrades`。原 HUD 補給箱與商店內升級按鈕已移除，`open_base_upgrades()` 共用同一入口。`base_upgrade_arc.gd` 以基地局部 `(0,0.6,0)` 的投影加固定右側 100px 為錨點，硬幣縮至原本 0.68 倍（命中直徑約 46px），固定 58px 行距由上往下排，中央最多向右彎 12px；少量選項不拉開填滿半圓。旋轉、縮放及平移只更新基地投影，選單的螢幕相對位移與大小不變，不再使用模型外框或畫面邊緣夾限；靠邊時可隨基地部分移出視窗，不獨立漂移。小於 800×600 的視窗才依視窗大小縮放整組。

`base_upgrade_coin.gd` 沿用 CardButton 的相機輸入阻擋契約，只有固定圓形範圍可點；金屬外圈與刻紋、法術圖示及 hover tooltip 呈現選項，不再在硬幣旁顯示名稱。Hover 微浮起、按下微縮，選定後播放既有放置音效並收合。點空白、Esc、開波或進入事件鎖也收合；關閉後停止處理。沒有全畫面遮罩或獨立升級彈窗。商品與升級硬幣可同時操作；購買及刷新不再因硬幣選單可見而被拒絕。

升級說明（使用者修正）：14 項中英 `upgrade.*.detail` 只描述法術實際效果及取得頻率，不再列塔種組合。Lv.2／3 明寫「下波起，每波」以及張數；Lv.4 明寫「立即一張，僅此一次，之後不按波次發放」。BaseUpgrades.description 從對應 CommanderSpell 格式化 damage／radius，神射手從本局 starting_spell 讀取並加 20；文字仍由遊戲文本編輯器維護。基地周遭只保留等級文字與塔形進度：每座實體塔對應一個輪廓，每排五個，依當級門檻顯示 5／10／15 個；已完成亮金色，尚缺保留暗色輪廓。里程碑已記錄時整組保持亮起，避免拆塔後誤以為解鎖失效；滿級只留等級。Tooltip 以 280px 換行，避免長效果跑出視窗。條件判定／里程碑快照／發牌規則不變。更新後 `base_upgrade_coins.tscn` 62 checks 通過（`effect-text-console.log`），包含實際 200 傷害／1.5 格顯示與條件提示移除；翻譯 import exit 0，有退出清理警告。

基地彩蛋：CardShop 在相機完成點擊／拖曳仲裁及 GUI 路由後計算有效基地命中。5 秒滑動時間窗內點五次觸發，從觸發起冷卻 2 秒，且上一束仍存活時不再計數。選單已開時再點基地保持開啟並繼續計數，其他空白處仍收合；戰鬥中可觸發彩帶但不開升級。單位遮擋、持牌／拖牌、暫停、事件鎖及轉場仍優先。`base_confetti.gd` 沿用 VictoryConfetti 的色彩、形狀及繪製，基地特有 48 片、向上初速 280–360 px/s、約 0.8–1 秒到頂後落下，2.6 秒內清除；結算本身仍用原 24 片短動畫。使用者 `Easter_egg_sfx.mp3` 原檔副本 `assets/audio/ui/easter_egg.mp3` 長約 1.224 秒，以單一 AudioStreamPlayer 經 Combat、-8 dB、不循環播放，完整播放一次；檔案 SHA256 與來源一致。最多同時一束、無逐粒子節點、不改金幣／升級／遊戲亂數。暫停凍結，結算清除並停止音效，離場隨 ShopView 釋放。更新後 `base_upgrade_coins.tscn` 65 checks 通過，涵蓋超過五秒排除、分散四秒點擊仍觸發、48 片／更高後落下、聲道／音源接線及防堆疊；日誌 `egg-sound-console.log`。GPU 畫面及實際聽感未驗收。

選項仍由 CardShop 讀取累計 5／10／15 座不同防禦塔首次參戰的開波快照。同波新參戰塔一起計入，準備期新建或撤回不增加進度，同塔跨波或疊升也只計一次。升級後，只顯示當級符合條件的方案；每級免費選一次。未達門檻僅顯示等級與圖形進度，滿級只留等級。Lv.2／3 下波開始發牌及 Lv.4 即時決戰法術不變。測試入口 `tests/cards/base_upgrade_coins.tscn` 驗證九格保留、導航不被基地保留區阻擋、預擺拒絕、基地外放塔、圓形命中、真實 GUI 點選免費升級、空白收合、800×600 的五選項壓力配置及鏡頭跟隨；五選項壓力配置是呈現測試，並不代表五座塔可同時解鎖全部 Lv.2 方案。搭配 `commander_spells.tscn` 與 `deployment_ui.tscn` 驗證正式升級及輸入流程。測試輸出於 `.godot/test-results/cards/base-coins/`，headless 不代表 GPU 外觀已驗收。

小弧線及彩蛋版 headless 結果：基地硬幣 60 checks、部署 UI 31 checks、指揮官法術均通過，使用 `--max-fps 60`；新增四個旋轉方向×三個縮放倍率的相對位置檢查、少量選項的固定間距、真實五連點、過期點擊排除、冷卻不堆疊及彩帶清理。日誌為 `compact-console.log`、`deployment-compact-console.log`、`commander-compact-console.log`。基地／法術第一次退出有 ObjectDB／resources 清理警告；基地 verbose 復跑仍通過，未再出現 ObjectDB／resources 警告，但有 StringName 清理訊息（`compact-verbose-console.log`），未據此判定警告根因。

首版教學流程回歸通過。教學第一次以 `--fixed-fps 60` 執行時，實際時間驅動的 hologram 脈動、焦點淡出及慶祝清理三項失敗；未修改測試預期，改用 `--max-fps 60` 按實際時間重跑後 failures=[]。初次失敗與重跑日誌分別保留為 `tutorial-console.log`、`tutorial-realtime-console.log`。

兩版 headless editor `--import` 均 exit 0，產生硬幣介面、回歸及彩帶腳本 UID；退出各有一筆 ObjectDB instance 清理警告，紀錄為 `import-console.log`、`import-compact-console.log`，不宣稱零警告。

Boss 距離設定的編輯器回歸亦已於 2026-11-29 以 headless 真實 editor/plugin 執行 `--editor -- --test-wave-editor` 通過，包含兩欄變更追蹤及儲存／重載；啟動曾有 Safe save 警告，但測試資源儲存與重載斷言成功，完整輸出保留於 `.godot/test-results/enemies/boss-routing/editor-check.log`。延長接道的地塊落下延遲總長限制為 0.26 秒，連同 0.34 秒落地動畫，維持在 Boss 落地前完成；實際 GPU 畫面未驗收。

Boss 出生路線由 `scripts/enemies/spawning/boss_approach.gd` 在開波排程時固定。先自基地沿雙向有效接口 BFS 計算最短道路距離，再按 BFS 層次累計路線 `threat` 與 `num_towers_around`；同樣長度的路徑選累計 threat 較高者，再選累計鄰塔較高者。評分涵蓋接點到基地之前的所有既有道路格，不含基地格，也不替尚未建立的臨時接道虛構威脅。累計鄰塔是逐格暴露，同一塔可能跨多格計入，不是去重塔數；threat 仍為塔的設定權重，不是即時 DPS。每個接點採最短路徑，因此不宣稱求得全地圖任意繞行的最大威脅路線。

攻城巨獸出場前最多 1.1 秒，鏡頭移向排定的落點，關卡音樂淡入〈The Chromatic Spiral〉。鏡頭沿用玩家的觀看角度，著地後停留 1.65 秒，再用 0.65 秒回到原構圖。玩家可以拖曳或使用滾輪立即接手。撞地聲、揚塵與震動跟隨實際著地訊號，0.375 秒後巨獸揚頭吼叫。吼聲起音時，畫面以巨獸頭部為中心產生一秒的徑向模糊與沿鏡頭震動方向的拖影，HUD 維持清晰。音樂走 BGM，撞擊和吼聲走 Combat。

攻城巨獸在標準與挑戰難度都有 2400 生命。每 6 秒停步大吼 1.2 秒，若正在重踏或施放癱瘓，等動作完成再開始。第 16 幀拋出 4 名精銳士兵，沿巨獸固定路線前後 5 格內分散落地，排除基地。士兵沿各自剩餘路線行進，擊殺不給金幣，不占收藏家的召喚鼠上限。召喚者死亡不移除已出場的士兵。

在 Blender 執行 [reinforcements.py](../tools/assets/blender/art_slice_g/reinforcements.py)，以原有巨獸 GLB 製作 30 fps 的俯身揚頭與士兵翻轉動作，輸出同目錄的 reinforcements.blend 和 Godot 的 ravager_call.tres、elite_flight.tres。引擎以戰鬥時間控制動作與拋物線。血法師對真正恢復生命的目標播放紅色上升粒子，粒子大小與高度依目標模型調整。

巨獸的頭、長鼻與象牙共用頸部樞軸，鞍座與騎手隨身體移動。模型高 2.7 個遊戲單位，GLB 共 7 個網格、7 個表面、1 個材質、6,310 個匯出頂點及 2,920 個三角形。Blender 動作源檔為 [landing.blend](../tools/assets/blender/art_slice_g/landing.blend)。重建時先執行 `ravager.py`，在 Blender 執行同目錄的 `landing_roar.py` 烘出 24 fps 的頸部旋轉，再執行 `tools/assets/build_enemy_art_g.gd -- --only=ravager`。在 Godot 對 `tests/enemies/boss_arrival.tscn` 按 F6 可觀看巨獸沿四座哨塔旁的折返道路行進。抵達城堡後會自動重播，也可按 R 立即重新開始。

候選必須滿足 WaveDefinition／Inspector「Boss Arrival」兩個硬門檻：`boss_min_goal_distance` 預設 6 格（出生中心至基地的格座標直線距離），`boss_min_route_length` 預設 8 格（出生中心至基地行走步數，包含臨時接道）。各允許 0–64，0 表示停用該項限制。通過門檻後依序比較：延伸阻擋格較少、接點非基地／出生點、接點屬完整入口道路、完整路線累計 threat 較高、完整路線鄰塔累計較高、延伸空格較多、出生中心距基地較遠。完全同分保留固定遍歷順序，沒有隨機抽選；這取代原本只比較接點單格鄰塔與威脅的規則。

優先試三格延伸；若沒有任何候選同時滿足門檻，逐格增加延伸長度，最多 `max(3, max(最低步數, ceil(最低直線距離)) + 3)`。延伸段不得穿過基地／出生點，也不得與後續已選道路重複折返；延長時 `connectors` 提供每格臨時接道給 EnemyWave 顯示，仍不改寫 GridMap 或普通敵人導航。3×3 空地依舊允許邊角重疊，既有地塊不重複生成。若有界搜尋仍無合法候選，排程回報失敗，不降低距離或退回普通出生點。距離門檻納入波次編輯器的文件變更追蹤與資源儲存。

2026-11-29 headless 驗證：`tests/enemies/boss_arrival.tscn`（包含 `boss_route_selection.gd`：整路威脅勝過接點密度、威脅同分看整路鄰塔、同長分岔、確定性、短地圖延長、兩項距離、連續無重複路線、延長地塊生成／清除）、`tests/levels/wave_spawn_groups.tscn`、`tests/balance/rules.tscn`（72 checks）通過。退出部分行程仍有 ObjectDB／resources 清理警告，不視為零警告；未跑 GPU 畫面驗收。首領回歸輸出位於 `.godot/test-results/enemies/boss-routing/`。

剩餘法術呈現由 `attack_visuals.gd` 統一調度，`spell_patterns.gd` 保存控制／支援符號的純數值快照並寫入同一 ImmediateMesh，最多 24 組短暫效果、另加一個雙區待確認標記；不持有敵人或塔參照。傷害、狀態時間與卡牌消耗沿用原規則。十種法術的 Resource 新增 accent_color，使卡面、瞄準與施法符號配色一致。

| 法術 | 施法呈現 | 聲音 |
| --- | --- | --- |
| 援護射擊 | 三支較疏的斜落箭 | 射擊來源加速、縮短至約 0.304 秒 |
| 齊射 | 十二支交錯落點的斜落箭 | 原齊射聲變速加疊音，約 0.569 秒 |
| 定點狙擊 | 單支較長粗箭、收束準星；落點讀實際最近目標的當下位置 | 射擊來源提速至約 0.253 秒 |
| 雙區轟擊 | 第一區持續標示且可取消；兩區確認後各自斜落砲擊 | 重砲略降調、降低增益，約 1.616 秒／區 |
| 延時砲擊 | 0.8 秒倒數圈與既有在途砲彈；真實命中後才播爆炸，沒有第二段飛行或額外傷害 | 短蓄力音＋降調重砲尾韻，約 0.28／1.972 秒 |
| 束縛 | 淡紫色內收鏈環 | 下降音高與顫音，0.65 秒 |
| 固守命令 | 青色盾徽與擴散圈 | 三音和弦，0.65 秒 |
| 全線備戰 | 金色三枚集結箭頭 | 三段上行音，0.62 秒 |
| 援軍 | 綠色雙箭頭，保留兩名士兵錯開落地 | 雙拍與上行音，0.48 秒 |
| 最後防線 | 淡藍大盾徽與停止符號 | 低頻衝擊加高音尾韻，0.85 秒 |

支援／控制符號均約 0.65 遊戲秒淡出，不代表其所在地持續施加狀態；敵人原有狀態圖示仍由實際狀態管理。狙擊不保留 Node 參照，離場不會追蹤已刪除的目標。新增音效仍共用四個 Combat 聲道／-8 dB；全部離線製作、無執行期合成。2026-11-29 headless `tests/cards/commander_spells.tscn` 通過：包含正式手牌施放、雙區確認／取消、狙擊單體、束縛／癱瘓、兵營護盾與臨時士兵排除、塔解癱、延時命中、效果上限與清理。未執行 GPU 畫面與實際聽感驗收。

重砲法術在 `attack_visuals.gd` 使用單枚斜落的低面數砲彈：0.12 秒加速抵達後呈現亮芯、橙色衝擊環及八片碎屑，衝擊環擴張至原法術半徑。整組 0.58 秒清除、最多八組，幾何併入既有 ImmediateMesh；無逐彈節點、額外粒子發射器或傷害 Timer。飛行只負責呈現，原 200 傷害／1.5 格與施放當下結算不變。落點播放一次 `assets/audio/spells/cannon.wav`（原檔裁切 0.065–1.60 秒，約 1.535 秒），使用共用法術音效池、Combat／-8 dB；暫停及離場沿場景生命週期處理。headless 回歸涵蓋島外施放、單次傷害、音效不重播及效果清除；尚未驗收實際 GPU 畫面及混音。

法術瞄準使用地圖平面與格中心。範圍型法術可在空格與島外施放，半徑以地圖格單位計算，敵人高度不影響範圍距離。完整範圍圈及敵人腳下標記由 spell_aim.gd 呈現，CommanderSpell.targets_in 同時供預覽與傷害結算使用。援軍驗證道路，兵營強化驗證指定建築。非法落點使用紅圈與叉號、拒絕音效及牌面微震。射擊使用六支斜向落下的箭矢（約 0.11–0.155 秒抵達、0.3 秒清除），閃電使用上寬下窄的實心藍色折線與白色內芯（0.28 秒清除），援軍模型以遊戲時間錯開落地；施放擴散圈最多保留 16 個。箭矢只負責視覺，傷害仍在施放當下結算一次。箭矢最多 96 支、閃電最多 8 道，不新增逐箭節點。兩者分別使用使用者提供並剪輯的 shooting.wav（0.45 秒）與 thunderbolt.wav（0.91 秒），四個固定法術聲道走 Combat、-8 dB，不占用塔的音效池。原檔副本、裁切參數及重建方式見 tools/assets/audio/spells/README.md。回歸入口為 tests/cards/commander_spells.tscn。

本文件保留系統責任、演算法與功能細節；開發共識見 [AGENTS.md](../AGENTS.md)，專案結構見 [architectures.md](architectures.md)，遊戲體驗見 [首頁](../README.md)，接手快照／本次驗證見 [HANDOFF](HANDOFF.md)。正式關卡與獨立試驗場景的行為分開描述；下文的 64 隻自動生怪及單塔工具屬於獨立試驗流程。兵種與塔的即時數值以 `assets/data/` 為準，歷史摘要放在 `reports/`，當次測試 JSON／截圖放在 `.godot/test-results/`，不能將舊摘要視為目前通過證據。

目前共用保留雙向道路與環的路網。Add 模式兵種先用正成本探索有限候選，再依原始 evaluation 與 strict threshold 篩選；Tile Cost Reduce 為 Max／Min 的兵種依同一已提交路網精確求解，不使用普通候選池。合格候選共用 Uniform／Softmax、交通權重與確定性配額；Soldier 及新六兵基準 Uniform，Quickfeet／Heavy 基準 Softmax。WaveSpawnSchedule 在開波前固定完整行程與數值，鼠群以整群分配後展開個體，只打亂出發順序。正式關卡依 Resource 的人數與刻度手動開波；64 隻自動出兵只屬獨立舊場景。普通導航不使用全域 DAG、ZDD 或 Yen。

Construction Prototype 是獨立可選擴充：`construction/` 保存草稿、隔離預測與兩種幾何效果，仍由 TowerMap 提交及原生 RoadPortalGraph／RoadSpecialRoutes 規劃，未另建敵人尋路系統。TilePreset 的明確接口與塔偏移經 `map/tile/construction_layout` 產生預覽／驗證／提交共用聯集；TilePlacement 保存本局允許接口，空字典相容舊地形。批次放置保留手牌直到成功，只有最終合法拓樸進入歷史；開始波次先驗證完整排程，直接 EnemyWave 入口也不能略過草稿。未安裝管理器的 Frontier 維持即時規則。操作、數值、限制、測試及九組幾何對照集中於 [Construction Prototype](construction_prototype.md)。

Tower Tile Editor 讓非空 tower_footprint 覆蓋每張卡的塔體占位，空值保持舊 TowerDefinition 語意。塔體與道路以放置原點旋轉；tower_offset 是邏輯錨點，塔朝向另疊加 facing_steps。TowerMap 一次排除完整塔體並驗證接口／端點／固定行程／自訂兵營駐點，再建立一座塔與全占格映射。卡牌與塔保存幾何快照，升級不重鋪道路，模型偏移不移動邏輯中心。獨立工具維護使用者資源及 catalog，透過原 shop override 套用候選權重；候選預測重用隔離 ConstructionSchedule，不改歷史、不取 RNG。欄位、存取／封存、入口與驗證見 [Tower Tile Editor](tower_tile_editor.md)。

腳本責任如下；場景仍使用原本的 TilePlacement／PortalMap／PortalOverlay 節點名稱。

Tower Tile Editor 的具名測試組合由 catalog 保存塔種＋配置 ID 成員與內建排除狀態，經同一篩選產生商店候選與補牌清單，並以獨立關卡的 TowerMap card_filter 驗證最終放置。切換時重開以清除舊組合實例；正式關卡不設定此篩選。塔體由 TowerBodyVisual 組裝兵器／基座與 Lv1–3 零件；地面交給 TileVisuals，不再逐格疊額外方塊／木板，兵營也不加舊補體。詳見 [道路修正](road_visual_and_placement_refinement.md)。

| 腳本 | 責任 |
|---|---|
| `camera/map_camera.gd` | 平移、縮放與鏡頭定位 |
| `map/tile/tile_constants.gd` | `TileConstants`：地塊模型 ID 與四向接口常數 |
| `map/tile/appearance/tile_appearance_constants.gd` | `TileAppearanceConstants`：柱距、木橋配置與地塊動畫預設值 |
| `map/tile/tile_placement.gd` | 卡牌地塊批次變更、鄰格模型刷新與座標拾取 |
| `map/tile/tile_parameters.gd` | 每格資料與變更通知 |
| `map/tile/tile_parameter_store.gd` | 依座標保留每格資料、每兵種成本陣列快取 |
| `navigation/road_graph_snapshot.gd` | GridMap → C++ 用的整數座標／接口陣列 |
| `navigation/portal_map.gd` | 重建、評分失效、原生／候選池規劃與抽樣 API |
| `navigation/routes/candidate_routes.gd` | 共用有限代表路線池、原始 signed 評分與 threshold 篩選 |
| 原生候選核心 | 批次展開、完整逐格去環、路長／節點／分段重建、去重評分與機率表 |
| `navigation/visualization/region_paths.gd` | 從距離表還原供預覽的同成本方向 |
| `navigation/visualization/portal_overlay.gd` | F1 兵種路徑與 vertex／F2 威脅、地塊參數查看與切換列 |
| `enemies/enemy.gd` | 沿出生時固定的逐格行程移動，抵達後刪除 |
| `enemies/spawning/enemy_wave.gd` | 每波 64 隻、每次 1 隻、間隔、重播與人數 |
| `enemies/rendering/enemy_visual_separation.gd` | 依 tile 分群、固定取樣上限的 O(N) 左右視覺分離 |
| `enemies/rendering/enemy_multimesh.gd` | 共用 mesh／走路 shader、密集 instance slot 與批次顯示 |
| `enemies/enemy_constants.gd` | 全域 `EnemyConstants`：波次、移動與候選搜尋預設值 |
| `enemies/rendering/enemy_render_constants.gd` | 全域 `EnemyRenderConstants`：步態、轉向與視覺分離常數 |
| `enemies/rendering/enemy_pose.gd` | 每隻敵人的顯示朝向、步態與動畫進度，不回寫邏輯狀態 |
| `enemies/presentation/enemy_wave_controls.gd` | 開始波次意圖與可用狀態，不負責尋路或生成 |
| `towers/tower_constants.gd` | 全域 `TowerConstants`：防禦塔共用預設值 |
| `towers/tower_definition.gd` | `TowerDefinition`：塔種名稱、模型、佔格、範圍與威脅 |
| `towers/tower.gd` | `DefenseTower`：共用實例基底、位置／佔格與可變影響資料 |
| `towers/tower_map.gd` | 放置／移除 API、佔格驗證、路網與局部影響更新；單塔右鍵工具預設關閉 |
| `cards/definitions/build_card.gd` | `BuildCard` Resource：塔與 TilePreset 的配對、價格、卡面資料與旋轉配置 |
| `cards/definitions/tile_preset.gd` | 獨立的名稱前綴與道路偏移 Resource |
| `cards/definitions/tile_preset_candidate.gd` | 每種塔的地塊候選檔案與相對權重 |
| `cards/card_placement.gd` | 手牌庫存、選卡、旋轉、預覽失效與成功放置後消耗 |
| `cards/presentation/card_view.gd` | 編輯器可預覽的場景 UI、卡面材質與塔圖示染色 |
| `cards/presentation/card_tile_diagram.gd` | 依配置複用可編輯的地塊格子場景 |
| `cards/presentation/card_hand.gd` | 保留既有卡面的手牌排列、疊牌與從底部插牌動畫 |
| `cards/presentation/card_fan_layout.gd` | 手牌／商店共用的間距與座標命中，商店使用淺弧，手牌展開時外側傾斜 4°、弧高 8 px |
| `cards/presentation/card_button.gd` | 提起時保留原牌下緣的點擊範圍，供正面與牌背共用 |
| `cards/presentation/card_preview.gd` | 單一 footprint mesh 與共用塔模型預覽 |
| `cards/shop/card_shop.gd` | 波次獎勵、商店庫存、購買與重刷交易 |
| `cards/shop/shop_constants.gd` | 全域 `ShopConstants`：經濟、排版與動畫預設 |
| `cards/presentation/card_shop_view.gd` | 商店價格、售後向右靠攏、重刷插牌、展開／收回與翻面動畫 |
| `enemies/troops/troop.gd` | 兵種數值、加權 evaluation、尋路、模型與圖示設定 |
| `enemies/troops/troop_catalog.gd` | 自動發現新增／刪除的 .tres，供地圖、波次及編輯器共用 |

實際搜尋演算法與路線池資料留在 `native/src/`；GDScript 負責資料、輸入、協調與顯示。

`TileConstants` 使用 `class_name` 註冊為全域型別，放置與快照腳本直接讀取 `TileConstants.DIRECTIONS`／`BASE_MASKS`，不用各自 preload，亦不需要 Autoload Node。四向位元順序與模型遮罩是 MeshLibrary 的固定契約，不是用來調整難度的參數。Godot 的 [具名類別](https://docs.godotengine.org/en/stable/tutorials/scripting/gdscript/gdscript_basics.html#registering-named-classes) 可直接跨腳本使用。

所有共用常數類統一使用 `class_name XxxConstants`、`extends RefCounted` 與大寫 `const`：`TileConstants` 管理地塊契約，`TileAppearanceConstants` 管理地塊外觀／動畫預設，`EnemyConstants` 管理敵人邏輯預設，`EnemyRenderConstants` 管理敵人顯示預設，`TowerConstants` 管理塔的預設。任何 script 都能直接使用，不需 preload、建立 instance、Resource 資源或 Autoload。

兵種設定存成 `assets/data/troops/*.tres`，不需為每個兵種建立 GDScript 類別。`Troop` 繼承 Resource，保留變更通知與評分快取失效機制；`TroopCatalog` 以檔案路徑保留共用設定。每隻敵人的目前血量、位置與行程獨立保存。一般共用常數修改後重新執行生效；已有場景覆寫的 `@export` 值優先於共用預設。

## 集中遊戲文本工具

Godot 主工作區「遊戲文本」由 addons/text_editor 提供，進入方式、分類及操作見該目錄 README。共同資料仍是 assets/translations/card_names.csv 的 keys／en／zh_TW，工具只允許修改後兩欄；不儲存任何 .tres 或改動價格、戰鬥、尋路、技能數值。GameText 將原先分散在腳本的中英玩家文案接到共同詞條，printf 的參數值與順序仍由原機制傳入；敵人故事與原 Resource 的資訊文字遷移時保留起始原文。RelicDefinition.description_values 與 localized_description 共用數值來源，工具預覽直接讀參數但不提供修改介面。

每筆兩語可直接換行，分類／搜尋涵蓋識別碼及完整文字；切換筆目保留草稿，原生 EditorUndoRedoManager 用於文字修改。重載以新文件模型取代草稿，不復用已確認捨棄的編輯狀態。必要命名參數與 printf 型別／數量必須保留，避免文字編輯刪掉動態數值；儲存前拒絕缺漏／新增錯誤參數與不完整大括號。原檔 hash 有外部變更時拒絕覆寫。CSV 解析支援引號內換行及雙引號 escaping；無改動不寫檔，修改僅重建改過資料列，保留其餘列與順序、BOM及既有換行。暫存寫入與讀回驗證後以同目錄 rename 替換，失敗不動原檔，成功通知 Godot 重匯翻譯；遊戲下一次啟動使用新文案。

驗證入口：text_document_check 驗證 CSV／衝突／佔位符／資源數值預覽；--editor -- --test-text-editor 實際載入外掛測試編輯／Undo／Redo／Save／Reload；text_editor_preview 擷取較小視窗版面。測試只寫 .godot/text-editor 副本，不寫正式表格。查詢是否改數值需比對本輪起始 Resource bytes，不能將本來的使用者未提交修改歸到工具修改。

## 遺物與敵人說明的資料來源

所有遺物呈現共用 `RelicDefinition.localized_description()`：將 `card_names.csv` 的多行描述模板以 Resource.parameters 格式化，再提供給三選一、進度、已持有詳情與圖示 tooltip／獨立試驗場。原始參數、百分比、倍率增幅、間隔倒數、疊加上限，以及塔成長／兵營部署數均讀來源，整數不保留 .0，非整數至兩位小數。冰霜的單次移速下降由目前強度與上限算出，敘述單次效果與漸近上限，不把強度0.18誤稱固定18%減速。右舷集中正確為×2.5／+150%；爆炸友傷對象為防禦塔、含自身。三選一保持原交易流程，只加大卡片至232×400，描述依語意分段／預換行，行距3px，必要時14px降至12px；debug重抽按鈕跟隨卡片底緣。切語言更新既有卡片文字，不重新抽獎、不改焦點或選取狀態。修改文案在CSV，改效果值仍在對應遺物Resource。

敵人進度資料共用 EnemyCodexText，分故事、行進路線與特殊能力段落；路線文字依 Troop 現有設定描述玩家可觀察結果，不顯示搜尋或分配演算法。快行兵避開重火力、重裝兵迎向火力、爆破手偏好塔群、盾衛與血法師選主力隊伍將走的道路，偵查兵只走最新可達完整路、飛翼獸沿最短道路飛行而非跨越空地、鼠群同群共路、普通兵多路分流；首領從密集防線旁的空地降落，接回道路向基地前進。每波路線固定不臨時換路，與特殊能力追蹤／治療不同；未遭遇敵人仍隱藏。EnemyAbility.describe 讀取實際技能距離、時間、目標數及幅度，不改技能執行。能力中的優先級／距離排序不列入玩家說明。

文字／版面專項：`tests/relics/descriptions.tscn` 遍歷21遺物×中英、三選一800×600、動態參數及敵人行為，並保存進度與三選一畫面；原進度驗證仍為 `--script res://tests/menus/progress_page.gd`。

## Tile 規格

MeshLibrary ID：石地 0、直路 1、轉角 2、獨立道路地塊 3、道路端頭 4、T 字路口 5、十字路口 6。所有模型共用 1 × 1 格尺寸、0.10 石面厚度、0.27 石底厚度及約 2/3 格道路寬度。石面位於 Y = 0；道路中心 Y = 0.01，轉角保留手動調整後的接合位置。直路預設沿 Z 軸；轉角預設連接 -Z 與 +X，其他方向使用 90 度旋轉。

示範地圖參考原型 `MapDefinition.frontier()` 的主幹：24 格長、單格寬的筆直橋面，不含側枝。橋中央位於世界原點。道路兩端延伸至地圖外緣，不需要額外端點模型。GridMap 使用 `cell_size = (1, 1, 1)`、`cell_center_y = false`；局部格心為 `(x + 0.5, 0, z + 0.5)`。

模型簡化自 `card-tower-defense/art/environment/skybridge_environment.gd` 的 `stone_tile`、`road_module`。沿用原型的幾何比例、暖灰石面與藍灰底座；道路統一使用較深的砂色，讓無裝飾的地圖也能辨識路徑。所有 tile 使用相同材質，不包含隨機色差或邊界變體。另依原型加入紅旗火炬起始點與藍旗水晶終點，位於首尾格中心並朝向橋面，起終點模型與敵人／戰鬥邏輯分開。

### 外觀變種與雲海

遊戲的 road_surface 依雙向接口生成連續路面，四格角只有四邊皆連通才填滿；外側倒角保留，內部沒有格線或路緣，塔旁沒有出口。塔／石地基礎與道路Y=0，路肩Y=0.065，以0.045格斜面銜接，形成凹槽。顯示 MeshLibrary ID 與原始地塊 ID 分離。原生 RoadEditGuard 的 block-cut 完整行程聯集 route_cells 決定米色／灰色，不能用候選池或配額替代；死路新增即使不重建導航也刷新。詳見 [道路與放置修正](road_visual_and_placement_refinement.md)。下述模型庫仍是邏輯資料／手工素材，不直接當作遊戲石路外觀。


連接類型與外觀分開：`TileConstants.base_item()` 取得原有 0～6 的連接類型，`item_for()` 套用 STONE／PILLAR／WOOD 外觀。MeshLibrary 保留原本 ID，新增 7～12 為六種道路的柱子版、13 為直線木橋；所有變種沿用原接口與旋轉。外觀不修改 TileParameters、兵種成本或原生導航。

`scripts/map/tile/appearance/` 中，`tile_appearance_constants.gd` 是全域常數類、layout 是不依賴場景的純選點演算法、tile_appearance 讀取入口圖並只更新有差異的 GridMap 格、tile_visuals 管理顯示與浮起動畫。三張遊戲場景均包含 TileAppearance／TileVisuals。直接調整 `TileAppearanceConstants.SEED_VALUE`、`PILLAR_RADIUS`、`TILES_PER_WOOD_BRIDGE`、`WOOD_SPACING` 後重新執行即可使用；不再透過設定 Resource 載入。

新增地塊時，先保留仍在入口、仍符合距離限制的既有柱子，以及仍為非入口直線格、仍符合間距的木橋；只移除失效位置並補足木橋缺額。新入口不會因為距離更近而排擠合法舊柱，新候選也不會讓合法舊橋重新抽籤。外觀配置因此與修改順序有關；相同修改順序與 seed 仍可重現。

地圖資料立即提交，TileVisuals 使用獨立、無碰撞的顯示 GridMap，原 TileMap 隱藏但仍提供資料與接口。第一次載入直接顯示最終地圖；之後只有新增地塊或外觀變種改變的格子參與動畫；純接口變更直接更新接合模型。舊顯示立即移除，新地塊與木橋從設定深度浮起，目前共用預設為 Y=-0.75、0.5 秒定位。柱子新增／移除時固定石質頂面，只讓柱身向下伸出／收回；柱子換木橋時，橋面浮起、原柱身收回。快速連續修改會以最新模型替換暫時模型並保留浮起進度，未改變的模型不重新播放。完成後回到 GridMap 的靜態合批，動畫管理器停止逐幀處理。可調整 `TileAppearanceConstants.ANIMATE`／`ANIMATION_DURATION`／`RISE_DEPTH`，也可在 TileVisuals Inspector 覆寫 animate／duration／rise_depth。每次修改仍掃描格子比對差異，只有差異格寫入顯示層；沒有每幀重建地圖或延後尋路資料。回歸入口為 `tests/maps/tile_animation.tscn`。

所有起終點必定設柱。首次以第一個起點開始，從已建好的入口節點中選出 3 格半徑外最近的一個，並要求與任何已選柱子距離都大於 3，再以新柱為中心繼續；更新時保留合法舊柱後再選取。距離採格心 XZ 平面的歐氏距離，等距以座標決定順序，終點與額外起點也參與排除距離。直路中央沒有入口就不額外插入柱子。柱子保留原道路頂面，沿用原型 terrain_mass 的分層折面語彙：倒角截面、略有起伏的石層，延伸至 Y=-4，並以不透明材質的顏色漸變融入雲海，不使用透明石柱。模型來源為 variants/pillar_support.tscn。

木橋在不含入口／柱子的直線道路格中，保留合法舊橋後以固定 seed 洗牌補選，數量目標是 floor(道路格數/16)，任兩木橋格心距離必須大於 2。位置不足時保留實際可放數量，不放寬條件；屬隨機貪心配置，不保證達到所有可能擺法的最大數量。模型沿用原型 bridge_detail 的六塊交錯木色窄橋面、兩側扶手與立柱，再加橋面下的承重梁；預設沿 Z 軸。新增道路改成岔口時，原木橋會自動恢復成合適的石路。新增死路也會更新外觀，但不因此要求重建入口圖或路線池。烘焙器把純色寫入頂點並共用 solid_color.tres；一般石路／木橋各為 1 個 surface，帶柱道路為純色頂面與特殊柱底共 2 個 surfaces。

`CloudLayer` 在 Y=-4 放置不透明底雲，Y=-3／-2 放置兩張半透明雲面，以不同雲形大小、密度、流速產生厚度與視差，流速為初版的 1.5 倍；兩層的最大透明度分別為 0.55／0.72。深度測試與 render_priority 讓雲不蓋過地面及除錯線。三層共用平面幾何及一張 256×256 無縫噪聲貼圖，貼圖在載入時生成一次；每個雲／柱底 fragment 僅取樣一次，不逐像素執行噪聲 hash 或多層 FBM。柱身的霧化範圍也改為 Y=-2～-4。沒有逐格雲物件、逐幀建圖或光線步進。雲面根據道路範圍加 padding 建立，新增格只有擴大邊界時才改尺寸。可隱藏 CloudLayer 整體停用雲海。depth 是底層深度，兩層雲面固定比底層高 1／2 格；若調整 depth，柱子材質 pillar_stone.tres 的 cloud_height／cloud_top 也應配合修改。

雲海與柱底漸變是 Compatibility／Web 的空間近似，不是體積霧；三層平面會增加滿版像素繪製成本。Compatibility 不支援 FogVolume，這裡不需要 Forward+ 或深度貼圖。見 [Godot 渲染器支援表](https://docs.godotengine.org/en/stable/tutorials/rendering/renderers.html)。

製作來源：tools/assets/build_tile_variants.gd 只產生柱子的可編輯場景（pillar_support.tscn，RoadSurface 在柱子地塊下使用）；舊木橋場景與模型庫產生工具已移除。造型與霧參考 card-tower-defense/art/environment/skybridge_environment.gd、art/sandbox/terrain_mass.gd、cliff_fade.gdshader、cloud_noise.gdshaderinc 與 art/diorama/production_profile.gd；執行時無跨專案依賴。

tests/maps/tile_variants.gd 包含配置、接口不變、起終點、模型高度、動態刷新與雲海高度驗證。

3×3 地形石柱的網格由 `tools/assets/build_stone_pillars.gd` 離線產生（依使用者要求由「大山」改為頂部比底部小的石柱，不用錐體、底面不只四方形；之後捨棄柱狀節理款，以層疊款延伸出三個變種）。共用造型：4～7 邊不規則石塊逐層微縮堆疊（底約 2.0、頂約 1.0），每層略偏轉與漂移，雲下只用一段，雲上每層側面切成兩段抖動岩層、每面不同石色；扶壁石柱一律從雲海下長上來貼著主體，裝飾只放在頂面上並依頂面傾斜高度下沉 0.03，不允許浮空石塊。頂面依使用者要求不平：沿隨機方向傾斜（斜率 0.12～0.32），沒有裝飾的較寬頂面約六成機率沿對角折成兩斜面（不是錐體）。三個變種以高度、削角（每個角以機率換成沿兩鄰邊截去的兩點）與裝飾區分：`stone_pillar_tall` 頂約 3.6、削角少而尖、頂上散落小岩石；`stone_pillar_grove` 頂約 2.7、大量削角、頂上一棵方塊樹（木幹＋兩層收分 0.85／0.8 的樹冠，含樹約 3.6）；`stone_pillar_ruin` 頂約 3.1、不規則削角、沒有裝飾的單純石頂（原斷石門依使用者要求移除，最高點約 3.25）。三座最上層的頂面都是苔綠色，其餘各層維持低處苔綠、高處淺灰。頂部實測約 1.01×0.94、0.87×0.89、0.98×1.01（要求 0.75～1.25）；三角形約 565／774／554。沿用 `pillar_stone.tres`（色塊明暗與雲霧漸變），不新增材質或 shader。原點為中心格表面，岩體在 ±1.0 內（3×3 占格內每邊留約 0.5），底部到 -4.8 沒入雲海，最高點比最高的塔（兵營約 1.62）高約 2。修改後用 Godot 4.7.2 執行 `godot --headless --path . --script res://tools/assets/build_stone_pillars.gd` 重建。

遠方裝飾島嶼（Art Slice G）由 `scripts/environment/distant_islands.gd` 依地圖邊界在 CloudLayer 下環狀擺放，網格是 `tools/assets/build_distant_islands.gd` 離線產生的 `assets/models/environment/distant_island_0～2.res`。建模工具的 `face()` 翻轉朝外法線時必須同時反轉頂點順序：Godot 依繞向（順時針為正面）剔除，只改法線會讓面內外顛倒，原本會被剔除的背面就露出來。疊放的部件不可共用平面，草地與土層、土層與第一塊岩石、石柱／石塊／樹幹與草地之間一律互相嵌入 `SINK`（0.02），避免島嶼上下浮動時兩面搶深度而閃爍。修改工具後用 Godot 4.7.2 執行 `godot --headless --path . --script res://tools/assets/build_distant_islands.gd` 重建三個 .res。材質 `distant_island.tres` 使用 pillar_fade（haze 0.42、bob 0.07、不吃雲影，見「材質組合與 shader 合併」）。

## 操作

- 點卡片或 1～9：選擇對應手牌；再次選同卡取消。也可按住手牌拖到地圖後放開放置，拖曳過程沿用位置 hologram 與旋轉提示。
- 選卡時左鍵：一次放下塔、底座地塊與周圍道路，成功後消耗一張；R 或右鍵順時針旋轉，Esc 取消。在同一格的 hologram 停留 0.5 秒後，塔上方會浮出 R 鍵與順時針箭頭提示；換格、移入 UI 或取消選卡時隱藏。
- 準備期點上方暫停按鈕旁的小型補給箱，開啟四張塔牌與重刷牌；啟用指揮官時點基地模型改開硬幣升級選項；點上方按鈕、商店外側或 Esc 收回。商店關閉時不顯示底部牌堆。
- 地塊由建造卡加入，未選卡時點擊空格不會放置道路，也不顯示單格預覽。
- 未選卡時單擊右鍵：不放置、不移除防禦塔。舊單塔編輯工具只供隔離測試明確設定 `TowerMap.manual_input_allowed = true`；預設關閉，不隨取消選牌、暫停恢復、商店關閉或波次切換重新啟用。
- 右鍵拖曳（可從卡牌與其他 UI 起拖）：以滑鼠相對目前 focus 投影（畫面中心）的前後向量計算有號角差，跨越 ±π 仍累積最短角差；未超過轉速上限時，順時針／逆時針一圈對應地圖同向一整圈，不受圓半徑、解析度或縮放影響。只改 azimuth，不改仰角、距離、縮放及地形。地面、柱側、天空、卡牌及其他 UI 都可起拖，不再掃描 GridMap 模型判斷天空。Camera3D 的 `orbit_drag_threshold` 預設 4px，超過才啟動旋轉；`orbit_dead_zone` 預設 16px，前後任一向量落入中心範圍時不計角差。相機在 GUI 前暫存右鍵按下，拖曳時攔截，若放開前未超過門檻則在 deferred 階段依原位置／修飾鍵遞送按下與放開，保留單擊右鍵旋轉卡牌或試驗場單塔工具；拖曳不觸發這些點擊。實際旋轉在 Camera3D 的 `_process` 以單調時鐘的真實秒數推進，每幀轉角限制為 `maximum_orbit_speed × real_delta`，目前預設 360°/s，不受 1x／2x／4x 或零 time_scale 影響。同幀滑鼠角差累加後除以真實 delta，得到目標角速度並夾在 ±`maximum_orbit_speed`，每幀取用後清零；沒有未完成角度或多圈佇列。只對目前角速度做 `lerp(current, target, 1-exp(-response × real_delta))`，`response = log(100) / orbit_smoothing_seconds`；預設 0.15 秒消除 99% 速度差。加速、減速、反向與放開皆用同一條響應：滑鼠停止移動或放開後目標角速度為 0，速度低於 0.01°/s 時歸零，不再使用獨立緩停動畫。角度位移採此速度響應的精確積分 `target × delta + (previous-target) × follow / response`，使持續相同輸入時的過渡不依賴幀率；釋放時沒有新的旋轉目標，尾段轉角約為當前角速度 / response，與先前畫幾圈無關。未超過轉速上限的圈數在速度收斂後維持角度比例，超過上限的輸入不補轉。新的鏡頭手勢、離開視窗、失焦或 navigation lock 立即重設輸入與速度。旋轉開始後跨過卡牌或 UI 仍持續。暫停時相機保持運作，但原點擊仍經 HUD 的遊戲輸入鎖定，不推進時間。
- 滾輪縮放，左鍵由卡牌以外拖曳平移，中鍵不控制鏡頭。達共用 `orbit_drag_threshold`（預設 4px）才平移，未達門檻則放開後遞送原左鍵點擊，保留放塔／UI。CardButton 以 `camera_drag_blockers` 群組提供含縮放、旋轉及 hover 延伸的實際命中區，手牌、商品、牌背與重刷牌（包含停用牌）保留左鍵卡牌操作，不開始鏡頭平移；只在按下時檢查。捕捉後的移動與放開在相機 `_input` 處理，可跨過卡牌／價格及其他 GUI 持續平移，放開立即停止；離窗、失焦或 navigation lock 清除捕捉，須重新按下。最遠縮小為初始鏡頭的 0.6x（Camera3D 的 `minimum_zoom_scale`），放大仍沿用 `minimum_size`。拖曳直接將鏡頭 focus 的 X／Z 夾在初始中心 ±`pan_range` 內（預設 ±24，形成 48×48 的正方形）；不檢查畫面四角、雲層幾何或視窗比例，縮放不會推移中心或改變拖曳邊界。暫停時同樣適用。
- F1：切換本波每個兵種的完整路徑與目前路網的 vertex 圓點／V 編號；soldier 青色、quickfeet 金色、heavy 紫色，共用路段並排顯示。
- F2：切換 threat 熱圖；指向地塊查看參數，越紅代表威脅越高。
- R／起點按鈕：多起點場景切換目前查看與下一波使用的起點。

兩個圖層可獨立切換，預設全部關閉；開啟任一圖層後才顯示除錯切換列與說明。一般遊戲保留卡牌文字、價格與金幣數字，不顯示滑鼠懸停 tooltip、手牌操作提示、張數與常駐波次統計。兵種與分配方式由波次資源設定，起點上方的對話框手動開始下一波。

## 建造卡

異種塔不採升級預覽。`TowerMap.upgrade_target(cell, card)` 可依所持卡牌過濾塔種，只有相同 TowerDefinition 才回傳升級目標；不傳 card 的既有占格查詢契約保留。CardPlacement 游標補償與 show_upgrade、TowerMap validate／place／construction_plan 及批次草稿預覽共用此規則。不同塔種走普通放置碰撞檢查，保留所持塔的完整模型、道路與射程並標示非法，不能消耗卡片或升級其他塔。旋轉專項亦驗證異種重疊後的錯誤、完整預覽、無地圖 revision／塔等級變更，以及換回同種牌可正常升級。

放置旋轉以完整塔體占格的包圍框中心為支點。`BuildCard.rotation_anchor_offset(turns, initial_turns)` 比對選牌起始方向與目前方向的全體占格中心，產生配方原點的整格補償；只使用塔體，不把道路及射程算入支點。CardPlacement 的 `pick_card_cell()` 統一供預覽、滑鼠點放與拖放使用，道路／接口、塔體模型、兵營駐點與攻擊範圍都沿用同一個補償後配方原點，因此整組一起轉向。2×2 正方形四方向的占地完全固定；長寬奇偶不同的矩形在 90° 後中心落在不同格點子集合，取最近整格（每軸最多半格），補償每次從起始方向重算，完整四轉無累積漂移。起始方向採實際可用的 default_rotation／fallback，不硬編 0。

資料方法及 `place_selected(cell)` 等直接呼叫仍接受原有配方原點；地塊資源與已建塔的 placement_origin 仍使用原配方原點；第一關引導讓玩家自行選擇合法落點。游標下已有同種塔時優先使用原命中格供升級，不把升級目標移到旋轉後的補償格。獨立 construction_batch 已存在預擺項目的旋轉仍沿用該工具原點規則。

回歸 `tests/cards/rotation_pivot.tscn`：所有正式塔配置／四種起始方向、整圈無漂移與半格吸附上限；迫擊砲／交叉火力的 R／單擊右鍵／拖放、四格固定、預覽與提交、旋轉卡升級。實際渲染另輸出 `.godot/test-results/cards/pivot_<tower>_<turn>.png`；headless 亦可驗證資料及輸入。教學實際輸入測試把目標配方原點反算成游標格，仍驗證原教學指定地形落點。

三張地圖均包含 `scenes/cards/card_placement.tscn`。初始三張卡先抽塔種，再依該塔的候選權重抽地塊配置；Sentry 目前包含 Corner、Bridge、Flank、Blasting。放置成功消耗、失敗保留；波次結束可由商店補充。卡面使用 `scenes/cards/components/card_view.tscn`，可在 Godot 2D 編輯器調整。底紙與灰階卡框使用 NinePatchRect，獨立塔圖示使用 TextureRect，文字使用 Label；地塊配置示意使用共用場景範本。塔的 `icon`／`accent_color` 統一提供圖示與染色，同種塔的卡片因此共用同一色彩。

防禦塔 `BuildCard` 引用獨立的 `TowerDefinition` 與 `TilePreset`；後者的 `road_offsets` 為相對塔中心的 Vector2i 陣列，塔完整 footprint 的底座也會自動補齊。非空 preset.tower_footprint 覆蓋塔的預設占格，經 BuildCard 同步旋轉。道路可合併既有道路，保留既有地塊參數／合法外觀；遇已建塔完整占格時，由 TowerMap.card_ground 裁切道路並同步預覽／驗證／提交；新塔體重疊、石地、端點與設施保護仍保留。預覽以綠／紅顯示整組範圍與塔模型，滑鼠在 UI 上時隱藏。

Corner、Bridge、Flank 是人工命名的預設，分別為塔上方＋左側兩格、上方橫排三格、左側三格＋下方一格，沒有地形評分。新增／編輯／刪除方法見 `assets/data/tile_presets/README.md`；`tests/cards/tile_presets.tscn` 驗證塔專屬候選與相對權重、存檔與刪除、preset 變更通知、初始手牌及空清單的重抽處理。

`TowerMap.validate_card(card, cell, turns)` 只讀候選快照：同時加入整組地塊、排除塔 footprint，再以一次 BFS 確認所有起點仍能到達終點。它不修改真實 GridMap，也不建立候選路線池。`place_card()` 點擊時重新驗證，另外保護待生成／存活敵人已固定的剩餘行程；綠色預覽不是提交許可。成功才加入全部地塊、刷新受影響接口、登記塔與威脅資料，觸發一次入口圖重建，再發送新增地塊通知。失敗不產生地塊、塔、威脅或路網 revision 的部分變更。跨橋卡因此可同時新增繞路與堵住原路的塔，不會誤用修改前的道路判斷封路。

手牌由 CardHand 在 GUI 前捕捉左鍵按下與放開，移動超過 `drag_threshold`（預設 8px）才發出拖曳開始訊號並選中卡牌；未達門檻且在同張牌上放開則發出原本的選取訊號，避免 Button.pressed 重複觸發。手牌凍結捕捉中的 hover 排列，但滑鼠移動仍交給 GUI，讓 world hologram 能依目前 UI hover 正確顯示／隱藏。拖同一張已選牌保留旋轉，R／右鍵仍可轉向。放開時先清除捕捉，再由 CardPlacement 檢查目前階段、卡片索引、viewport 範圍及 GUI hover，呼叫既有 `place_selected` 重新驗證並提交；成功才消耗一張。放在任意可見卡牌上（自己、其他手牌、商品或牌背，包含停用牌）會取消選牌與預覽，不消耗卡片，也不觸發落點卡牌；以 CardButton.has_card_at 共用鏡頭的可見卡牌命中邏輯，包含縮放、旋轉與上提延伸，優先於一般 GUI hover 判斷。放在無效地塊或其他 UI 上則不消耗卡片並保留選取，仍不觸發落點按鈕。取消選牌／Esc、暫停、開波、商店或 ACT 鎖定、離開 viewport 與視窗失焦會取消拖曳；保留吞掉該次放開事件的狀態，避免取消後放開誤放。左鍵卡牌起拖不交給鏡頭平移或旋轉，商店商品與牌背仍維持點按購買／展開／重刷。

卡片與舊單塔工具共用 TowerMap 的驗證／提交流程；批次地塊由 `TilePlacement.add_cells()` 去重後一次刷新所有相鄰接口。地塊服務不處理滑鼠輸入，也不建立單格預覽；選卡時停用單塔工具的滑鼠輸入。預覽只在游標換格、旋轉或地圖失效時更新；被拒絕的預覽每 0.25 秒重試，敵人通過後可恢復，未選卡時停止逐幀處理。每次檢查成本為 O(地塊＋相鄰邊)，不枚舉路線。

新增地塊配置時，在 `assets/data/tile_presets/` 新增 TilePreset `.tres`，設定 Prefix Key 與 Road Offsets，再加入需要使用它的塔資源之 Tile Preset Candidates。每個候選有 Preset Path 與 Weight，各塔可引用同一地塊並設定不同權重；權重 0、失效檔案與空項目不參與抽取。新塔種則在 `assets/data/towers/` 建立 TowerDefinition，並加入 `scenes/cards/card_shop.tscn` 根節點的 Catalog；塔的 Card Price 決定新卡售價；Godot 點開 assets/data/towers/ 對應 .tres 後，在屬性檢視器最前方的「商店 → Card Price」直接輸入金額，儲存並重新執行即可。欄位沿用 card_price 儲存 key、整數且最低0、變更發出 changed；同種塔的不同地塊配置共用此金額，tower_tiles 配方不保存售價。商店與初始手牌先抽塔，再依該塔自己的候選清單及權重抽 preset。沒有可用候選的塔不參與抽牌。CardPlacement 的 Initial Card Count 預設三張；Cards 留空時隨機生成，填入 BuildCard 時保留固定初始手牌。舊的三張 sentry＋地塊組合資源已移除。資料、輸入、UI、預覽及世界提交各自獨立，不需複製管理腳本。`turns` 採 90 度順時針步數，原點為塔 anchor；API 的 `cell` 使用 GridMap 格座標。

命名分成兩個欄位：TowerDefinition 的 Name Key 指向塔名（例如 `tower.sentry.name`），TilePreset 的 Prefix Key 指向地塊前綴（例如 `tile_preset.corner`）；不要再儲存完整卡名。`BuildCard.localized_name()` 組合兩者，沒有前綴時只回傳塔名。商店標題列左側只顯示塔本名，右側靠右放金幣與實際售價；手牌左側顯示快捷數字，右側依語言排版：中文同一行，地塊前綴用 Medium、塔名用 Light，均為 16 px；英文分兩行靠右，上方前綴 12 px Medium，下方塔名 16 px Light。沒有前綴時不保留空白行。

`assets/translations/card_names.csv` 使用 Godot 內建翻譯，`keys` 欄使用點號分隔、小寫 snake_case 的穩定識別碼，`en`／`zh_TW` 欄放翻譯；加入新塔名或地塊前綴時新增一列即可。`card.name_format` 這一列決定組合順序與間距，因此完整純文字名稱為英文 `Corner Sentry`、繁體中文 `轉角哨塔`；卡面使用獨立前綴／塔名節點呈現對應字重與行數。Godot 匯入 CSV 後產生 `.translation`，已登錄於 Project Settings → Localization → Translations；預設依系統語言，缺少對應語言時回退 `zh_TW`。程式可呼叫 `TranslationServer.set_locale("en")` 或 `TranslationServer.set_locale("zh_TW")`，既有卡面會更新。`tests/cards/card_names.tscn` 驗證語言切換、獨立命名、標題列對齊與價格更新。

自製圖片：將 PNG 放入 `assets/sprites/cards/` 或 `assets/sprites/towers/`。塔種的 `assets/data/towers/*.tres` 設定 Icon／Accent Color；圖示以透明度作輪廓，統一染成較深的 accent（預設 darkened 0.45，可於卡面根節點 Icon Darkening 調整）。固定 BuildCard 資源可在 Card Artwork 指定底紙或卡框變種；隨機生成卡片沿用場景根節點 Default Artwork。預設卡面 144×208、圖示 64×64、NinePatch 四邊切片各 16 像素；卡框仍採灰階乘色，底紙保持原色。`scenes/cards/card_shop_view.tscn` 根節點 Artwork 可統一替換 Coin Texture 與 Card Back Texture（預設 gold.png／card_back.png），同步套用所有價格、餘額與七張卡背。編輯器預覽與變更會同步更新，沒有逐幀更新卡面。完整繪圖、切片及替換說明見 `assets/sprites/README.md`。

驗證入口為 `tests/cards/cards.tscn` 與 `tests/cards/card_preview.tscn`。

### 卡面資源編輯與熱更新

修改 TowerAttackArea.offsets 會經 TowerDefinition.changed 通知手牌及商店卡面。CardView 在編輯器合併延後更新，確認卡面、文字及價格子節點可用後才套用；節點重建完成時補上更新，離場實例忽略通知。已開啟場景若仍保存舊版根層 artwork，亦可正常更新，不需要為此修改 offsets 或重建資源；新場景仍使用 Visuals 作為選牌搖動的顯示層。`tests/editor/card_resource_refresh.gd` 在實際編輯器驗證新舊卡面、腳本熱更新、範圍資源變更、部分節點重建與離場通知。

### 回合商店

商店可用時，上方操作列顯示32px補給箱入口，關閉後底部商品區完全隱藏。按鈕可反覆開關；啟用指揮官時點基地開啟硬幣升級選項，未啟用指揮官或教學限制交易時仍開商店。開啟採0.18秒淡入與10px位移、收回0.14秒淡出，不顯示牌堆或黑幕。展開時，左下手牌疊起並暫停建造工具；商品標題列左側顯示塔名，右側靠右顯示金幣與價格，右下背面牌用於重刷四張塔牌，其價格放在卡片內的上方並水平置中，數字固定白色。購買後商品與價格立即移除，其餘商品在單排內向右靠攏，右端保留重刷牌，不留空洞；買入卡從畫面下方滑入疊起手牌的最上方。重刷保留重刷牌，圖示以二次 ease-in-out 在 0.5 秒內旋轉 360 度，四張新商品從畫面下方插入；旋轉期間不會重複扣款。金錢不足時，重刷牌與商品一樣淡灰且不可購買。點商店外的空白處或 Esc 收回，恢復手牌與建造。開始下一波時，商店自動收回並隱藏。每波只發一次獎勵，開關商店不會重抽商品。

手牌新增只建立一個卡面，消耗只移除對應卡面，既有卡面保持同一實例；快捷鍵與點擊索引隨順序更新。插牌預設 0.28 秒、商店靠攏 0.22 秒，位於 CardFanLayout。連續購買、快速收合或重新排版會從當前動畫位置接續，不把插入中的牌重新丟回畫面外；插入期間該手牌不接受點擊，商店靠攏／補牌時也短暫停用商品點擊。商店商品的固定索引與顯示序號分開，靠攏後仍購買正確商品。

商店直接顯示在遊戲畫面，不使用 Dimmer、全螢幕攔截區或標題面板。鏡頭平移／縮放可繼續操作；只有收回商店的那次地圖點擊會被消耗，避免誤放地塊。手牌以淺弧扇形展開，外側傾斜 4°、弧高 8 px；懸停時上浮並置頂，卡面放大。商店內容仍沿用 `CardFanLayout` 的淺弧排列：卡牌上端的中心位於同一圓弧上，旋轉角度沿圓弧切線計算，讓相鄰上緣平順銜接；高度不再另設獨立落差。最大旋轉 4°、相鄰邊緣僅重疊 8 個原始像素（正常顯示約 7 px），卡片統一縮至原尺寸的 82%。原始卡面場景維持 144×208，方便編輯素材。

Hover 沿卡牌自身上方提起 6 原始 px（正常顯示約 5 px）；手牌選中上提 24 原始 px（約 20 px），選中優先於 hover，不相加。Hand 的 `selected_lift`／`selection_seconds` 控制選中高度與切換時間，預設 24px／0.22 實際秒；hover 使用 CardFanLayout 的 6px／0.14 秒。切換、移開或取消選中都從當前位置接續 Tween，上提與命中區的 `hover_lift` 同步過渡。選中卡面在可編輯的 Visuals 子節點以 ±0.15°、3.6 秒週期輕晃，選取振幅在 0.22 秒內淡入／淡出；CardView 的 Selection Motion 可調整幅度、週期與混合時長。只有正在選中或淡出中的卡面逐幀更新搖動，速度獨立於 1x／2x／4x；暫停依場景樹凍結。外層 Button 不跟著晃動，所以命中與拖曳穩定，且不與布局 Tween 競爭。所有卡牌維持原尺寸與順序，不放大或置頂。正面與牌背共用 CardButton，提起時保留原位置下緣的命中範圍；CardFanLayout.pick 也使用當前命中延伸，讓選中牌移開 hover 後仍可從原下緣操作。命中依旋轉／縮放後座標，只在實際滑鼠移動時重新挑選；動畫不會反覆觸發布局，折疊時清除上提與焦點。

卡片 hover 資訊由 CardPlacement 下單一 `CardHoverNote` CanvasLayer（layer 5）讀取手牌／商店已有的穩定 hover index，不建立另一套命中或交易規則。`scenes/cards/components/card_hover_note.tscn` 保存三張橫長便利貼：傷害、攻速各為 152／170px ×至少30px，描述為 260px ×至少60px，內容增加時自動長高；只顯示這三項，不顯示塔名、射程、基礎數值或描述標題。一般三貼左側重疊卡牌右緣5px；商店最右側尚未售出的塔卡則改為三貼右端對齊左緣5px、向左展開（不包含刷新牌），依實際商品位置判定，售出後自然更新最右側商品，取 Visuals 的實際 canvas transform（含扇形、縮放與搖動）跟隨位置與角度，0.18 實際秒依序裁切向外展開，左展開時保持紙張右端固定。靠螢幕右／下緣時整組向內收，仍與卡牌重疊貼合，不另漂浮到上方。所有 Control mouse_filter=IGNORE，不影響購買／選牌／拖牌或鏡頭仲裁。離開 hover 立即收起；切卡重新展開。買不起但尚未售出的商店卡仍能查看；牌背／刷新牌／交通卡不顯示塔攻擊貼片。收牌、開波、戰鬥、入口選擇、拖牌、暫停、離窗、失焦及轉場清除。

紙條只描述基礎塔卡：整數傷害讀取 default_damage×attack.damage_multiplier 後四捨五入；兵營改為每名士兵的 deployment.damage 與近戰 interval，避免將建築本身的 default_damage 當成士兵傷害。攻速按實際秒間隔分為 ≤0.6 快／≤1.2 中速／≤2 慢／其餘極慢；不從動畫推算。說明讀 `assets/translations/card_names.csv` 的 `tower.<id>.description`，攻速／射程短文案為 `card.info.*`；文字只在來源資料／語言變更時更新。六塔描述於翻譯 CSV 以引號多行預先做語意換行；迫擊砲移除不追蹤／可能落空文案、十字火力移除波次旋轉、舷炮描述兩側攻擊。每張貼片排版時先以字型實際字寬檢查各完整行，僅過長行逐級從原14／15px 降至最小12px；容器按文字最小高度成長，描述仍允許自動折行，不截斷文字。便利貼不顯示射程列；地面射程仍依真實形狀、以共用風格呈現。實際已放置塔的遺物／升級／配置加成仍由單位檢視讀實例值。


預設初始金幣 0、每波獲得 10、每張卡 3、重刷 1。`ShopConstants` 管理共用預設；card_shop.tscn 可在 Inspector 覆寫金幣、波次獎勵、重刷價格與 seed，塔資源的 Card Price 決定每次抽出卡片的價格；已抽出的 BuildCard 保存當時價格。購買扣款並加入手牌，同一商品不能重複購買；重刷只重新產生四張塔牌；輔助資源與 roll_traffic_cards API 保留，一般商店不使用。塔種使用洗牌袋補足四個位置，地塊預設則為每張卡依所屬塔的候選權重獨立抽取，因此可能重複同種組合。商店有自己的 RNG，不影響敵人選路。

可編輯 UI 為 `scenes/cards/card_shop_view.tscn`（商店整體）與 `scenes/cards/components/` 下的 `shop_slot.tscn`（卡位）、`card_back.tscn`（背面與圖示）、`card_price.tscn`（共用金幣與價格列）。商品正面沿用同資料夾的 `card_view.tscn`，Presentation 選 HAND／SHOP 會切換標題列配置。價格跟著正面一起翻轉與移動，點擊價格也能購買。動畫使用 Tween，沒有逐幀重建卡面。`tests/cards/card_shop.tscn` 驗證插牌、靠攏後購買、卡面實例保留、金幣、重刷、輸入隔離、消耗、波次切換、弧形重疊與快速收合；Web 可用 `tools/web/verify_enemy_web.cjs --shop` 比對當次原生輸出。

### 臨時交通設施與候選流量

`BuildCard.traffic` 引用 `TrafficStructureDefinition`，與 tower 互斥；不需要 TilePreset。`visual_definition()` 讓卡面及 hologram 共用模型、名稱、icon／accent；輔助卡在原地塊示意區畫簡短效果與初始波數。CardPlacement 保持原拖放／點選提交及價格快照；TowerMap 的 validate_card／place_card 分派至 TrafficStructures，回傳 Node3D（塔仍是 DefenseTower，輔助為 TrafficStructure）。

三份可編輯資源位於 `assets/data/traffic/`。旗幟的模型引用 `assets/models/traffic/flag_ground.tscn`，附一格石地與既有風格支柱，預覽與正式放置共用，隨設施到期／移除一起清除；基座屬於顯示，不加入道路導航。旗幟 NEAR_ROAD 要求 anchor 是空格，旋轉後 influence_offsets 中至少一格有未被塔占用的道路；拒馬、窄口 ON_ROAD 要求既有道路。所有設施拒絕端點、塔、兵營駐點與互斥設施。`occupancy_group`／`compatible_groups` 必須雙方明確允許才可同格。既有塔卡、直接道路新增及 ACT 路徑也會檢查設施占位。管理器從不呼叫 set_cell_item 或修改 blocked_cells，移除保留道路 item、orientation 與參數。

Troop 的 `body_size` 是單選體型，`tags: Array[StringName]` 保存 ground／flying／armored 等可複合特性；`has_tag()` 對三個體型只看 body_size，避免 free tags 產生互斥體型。未設定的新舊資源預設 standard、ground。設施 required_tags 採全符合，excluded_tags 任一符合即排除，沒有隱含兵種 ID 判斷。Phase 4 起拒馬要求 small＋ground，對 Quickfeet／鼠群／偵查兵套用 ×0.5；Soldier 與 Heavy 不受影響。窄口要求 large＋ground，flying 忽略地面設施。

權重資料流：原生搜尋 → CandidateRoutes 的原始分數及 strict threshold → `TrafficWeights.log_multipliers()` → `Distribution.build()` → 原 CDF 的 index／total → WaveSpawnSchedule。每個設施只要與完整路線任一格相交就加入一次 log(multiplier)，不因重複格或範圍較大重複計算。減去最大 log weight 再 exp，避免乘積溢位。全零權重會回傳不可用；其餘結果皆有限非負。正式效果與候選效果的機率快取分離，不使搜尋池失效。

有限候選與 threshold 不因旗幟放寬。若有效候選全不經過範圍、全經過相同倍率、只有單一路線，或整數配額未跨 CDF 區間，流量可不變。候選時明示「分流未變：候選路線或整數配額限制」。全零權重的候選顯示「下一波沒有正權重路線」，保留基準流量且不製造敵軍減少標記；正式排程仍依無路線規則拒絕開波。預設三份資源倍率皆正。

放置時 snapshot effect 及 remaining_waves，不即刻減壽命。wave_started 記錄既有實例；wave_finished 僅對這一批扣一次，零時移除並通知 PortalMap 更新效果。ACT 之間持續有效、最終波也扣除；提前 remove／tree_exiting 會清索引，卸載清空效果。模型只是純 Node3D，預覽不建立正式 TrafficStructure，不可能參與扣除。

WaveFlowPreview 同時持有 baseline 與候選 forecast。兩者使用同一 WaveSpawnSchedule.build(..., shuffle_departures=false)，候選以明確 modifiers 參數覆寫，不切換正式全域狀態。懸停只篩選已算好的入口／兵種資料；候選位置不變時不重建。`TrafficFlowDelta` 從互通接口判斷實際岔路，逐有向出口比較整數 visit count，達 `minimum_quota_change`（預設 1）才產生 ↑／↓。標記放在該出口的 0.65 格位置，投影後保持螢幕垂直；不含數字或百分比。增量箭頭沿螢幕向上漂移、減量向下，以實際時間推進，不受倍速影響；每個週期接縫平滑淡出／淡入避免跳回。Float Distance（預設 5px）與 Float Period（預設 2 秒）、顏色／大小可編輯 `scenes/traffic/components/traffic_delta_overlay.tscn`。流動中心線繼續使用 Phase 1 Renderer。

卡牌取消、無效位置、UI、離開視窗、失焦、暫停及開波清除候選；expiry／成本／幾何變更令正式預覽失效。所有已開波 pending/live 行程保持快照。原驗證與人工場景 tests/traffic 已刪除。

### 除錯顯示的資料

F1 直接繪製本波敵人完整行程中的相鄰格連線，不再從單一兵種的入口節點／edge 聯集推斷。準備期用相同 index／total 配額預覽每個出生群組及入口，且不洗牌、不消耗出發順序的隨機數；開波後切換為已固定的行程，包含尚未出生、已抵達或被擊殺的敵人，直到下一波配方載入。預設 soldier 青色、quickfeet 金色、heavy 紫色；色彩由各兵種資源的 Debug Color 決定，圖例列出本波兵種。同種兵共用線段只畫一次，不同兵種整條路徑各平移一條窄色線，重疊道路仍可看到每個顏色。

F2 以固定的 threat 尺度加深紅色與不透明度，0 不覆蓋。游標資料包含 threat、num_towers_around、terrain_id、movement_multiplier、damage_per_second、cover。關閉 F2 就停止每幀的地塊查看。

F3 舊除錯流量圖層已移除；Routing Sandbox 的準備期玩家中心線見下節，無獨立模式切換。每個除錯圖層各用一個 mesh，資料修改時才重建；敵人移動或出生不重畫，開波後塔／成本變更也不會把既有行程換成新候選池。F2 關閉時不進行每幀地塊查看。

`tests/navigation/debug_overlay.tscn` 驗證混合兵種、預覽與實際行程一致、共用線段的多色顯示、多入口、未出生敵人、下一波更新及圖層切換；亦驗證 vertex 編號與格子位置、路網更新、F1 開關與不逐幀重建，共用橋檢查使用獨立合成地形。

### Routing Sandbox：下一波敵軍與道路流量

正式關卡各入口只常駐固定點擊區的 `!`，字形以實際時間 ±10° 鐘擺搖晃，暫停凍結。Hover 才展開無圖示的「本地化兵種 × 數量」直列，直接依最終 WaveSpawnSchedule 的 start_index 與 Troop Resource 加總，包含事件增援；最多 300×234、垂直捲動。驚嘆號、間隙與清單共用 Hover 區，避免移入內容即收回；切換行仍篩選原入口／兵種流量，離開整組恢復全體。暫停、失焦、戰鬥或流程鎖清除提示。

每個入口都使用相同的開波命令，點擊驚嘆號會開始整波，不是只啟動該入口；清單在菱形標記上方展開，兵種列外觀固定，點擊列或清單留白皆可開波。HUD 保留 EarlyStart 作為既有波次 controls 的唯一開波入口，其餘 EarlyStart2、EarlyStart3… 轉送至同一命令；共用開場動畫進度，同步鎖定／收回，重複點擊不會重啟計時或重複生怪。清波、ACT 新增入口、暫停及重開會同步更新全部按鈕；各按鈕獨立投影與裁切。零配額入口仍顯示驚嘆號，展開後顯示 ×0。若路線暫時無效，使用與正式排程共用的入口分配 helper 顯示正確原定數量，不假造流量，也不誤顯示全波總量或零人。

`wave_flow_preview.gd` 監聽 LevelSession.preparation_changed、EnemyWave.routes_changed、PortalMap.graph_changed／plan_changed 與 tile_parameters.costs_changed（包含非目前選取兵種）。失效先清除舊 mesh，待導航不在 computing 時合併重算一次。直接呼叫 `WaveSpawnSchedule.build(definition, controller, first_id, false, additional_starts)`；與開波共用跨群組、跨入口的完整配額流程，僅略過出發洗牌，不使用 global RNG，也不修改 pending／committed routes。預測是當前有限候選池的分配結果，不是所有可能道路的機率。

`RoadFlowForecast` 對每份完整行程的相鄰格以 Vector4i(from.x, from.y, to.x, to.y) 計數，保留 all、by_troop、by_origin、by_troop_origin 四種彙總；相反方向不合併，重訪區段計入實際通過次數，非四鄰步驟略過。無有效排程時只顯示兵種清單、中心線清空。Hover 只讀已快取的「兵種＋入口」彙總並重建顯示 mesh，不重新取得行程或消耗 RNG；移至同一按鈕的標題、空白或捲軸時顯示該入口全部兵種，離開整個按鈕才恢復所有入口。每幀依實際 GUI 命中子控制項確認入口與兵種，避免列間切換暫時恢復全波。動畫相位只由篩選後的完整行程建立，全體資料只提供共同強度尺度，正反方向的幾何皆保持在道路中央。`RoadFlowForecast.animation` 依入口／兵種延後快取 `RoadFlowPhases`，相同行程只建立一份時鐘但保留全部流量計數。每條有向邊保留全部到達步數，每個實際連續轉彎另保留通過中央格的步數；不再對聯集網路做 BFS 取單一相位，避免長支路在匯流時中斷，或環路重訪消失。

`scenes/navigation/road_flow_renderer.tscn` 保留有向區段，正反方向疊在道路中央，每個道路格只建立一個不重疊的 quad，整批一份 mesh／ShaderMaterial。格內線形以 RGBAF ImageTexture 保存端點、流量強度、局部進度、兩端流量強度與相位列／基準步數，每個 primitive 使用三個 texel：端點、兩端強度／相位，以及兩端裁切法線；相位基準步數／查表列放於整數部分，局部進度 [-0.5,1] 放於小數部分。窄路最多48個 primitives，寬路依實際投影片段動態配置；直段在格內完全筆直，每個實際 90 度轉向（包括匯流／分岔）皆以半徑 0.22 的局部四分之一圓角銜接，圓角離開後仍為直線，不再對整段道路作 Bezier 彎曲。雙向道路正反方向使用完全相同的中央幾何，hover 保持中央位置，兩方向仍各自使用流量、寬度與行進相位。每個實際相鄰轉向按該轉向的抵達相位建立線形；所有路口的 90 度轉向均由「直段＋解析四分之一圓弧＋直段」組成，不再因路口有第三條邊而退回直角。圓弧以負的終端強度標記，shader 依精確半徑與有向夾角計算距離及進度，取代八段折線；中央幾何令圓心可直接由兩個弧端點相加得到。共用切線裁切面連接直段與弧線，避免接縫與內部端帽突出。不同流量的進出邊不再以固定較小流量畫整段弧線：每段保存兩端強度，shader 以 smoothstep 插值強度，並用 `Line Width×0.5×lerp(0.4,1,strength)` 推導半寬；線寬及透明度在每個接點連續，邊界仍匹配原有向邊流量。只平滑樣式，不改變幾何或行程動畫相位；資料紋理／draw call／primitive 數不增加。只有完整行程的起點／終點使用圓頭，並保留獨立相位集合；格子邊界及內部接點不畫端帽。內部裁切不做透明度漸淡，避免聯集 max 在接縫變暗，外側輪廓及真正端點仍抗鋸齒。shader 對同一格內線形計算聯集，以最大覆蓋透明度而非 alpha-over 合成，岔路重合不會額外加深；跨格 quad 不重疊，端點相位銜接。只保留一小段米白筆觸，高流量較粗、較清楚，前後漸淡至透明；道路其他位置完全沒有固定底線，沒有箭頭、虛線、粒子、Bloom 或 emission。surface_height 預設 0.075，保留深度測試、不寫深度、不投影。

相位查表把到達步數減去最小值後去重，相同抵達間距共用一列；單一到達時間的區段共用同一列。週期為 `max(4, 最長完整行程步數+1, ceil(2×Highlight Length))`。RGBA8 紋理每列每個整數時刻以兩組 16-bit 整數保存前後最近到達相位的距離（低／高 byte 分占兩個通道，避免 Web 浮點紋理讀回的截斷），shader 依小數部分精確還原最近距離，再沿用原 smoothstep 筆觸。每個有覆蓋的 primitive 固定查一次相位表，不隨路線數增加片元迴圈；透明區直接略過。相位紋理按篩選快取，hover 只首次建立該篩選的資料，不重設 shader 的 TIME。

準備期顯示；開場等待、戰鬥、最後完成與 ACT 新入口選擇立即清空中心線。暫停隱藏清單／中心線並清除 hover，恢復後顯示未選兵種的預測、開波標題與橫排圖示，數量需再次 hover；重開或卸載由場景樹回收。F1／F2 開啟期間只暫時隱藏玩家中心線，避免與除錯線／威脅混淆，原功能完整保留。

資料統計成本為已分配行程總步數，相位收集依去重行程總步數，查表建立／記憶體為週期乘以不同抵達間距列數；顯示重建依有流量道路格與有向區段，不每幀重算；shader 每格片元迭代實際 primitives，容量為每格最多 48（八個 90 度轉向各三段、四個直行及四個折返各兩段，加八個起終點半段），固定上限不隨路線數成長。此法增加少量片元距離計算以避免透明線段重疊加深。極大量群組仍可能造成同步預覽停頓，本階段沒有新增路線演算法或做容量上限宣稱。

自動驗證 `tests/levels/road_flow_preview.tscn` 與 `tests/levels/road_flow_continuity.tscn`；後者逐段檢查長短支路匯流、環路重走同邊、反向分線、抵達終點、週期接縫及 70 個抵達相位，實際渲染另取樣所有行程邊的中點與終點，以及亮段軟尾和遠離到達相位時保持透明；接點驗證另含四種朝向的突出區透明、路口圓弧及切線連通、雙向中央重合與獨立動畫、重合透明度聯集、真正端點圓頭與滿容量十字接點；另在四種朝向、流量 1／16 的雙向寬窄過渡上實測 56 個輪廓寬度，驗證弧線與直段接點樣式連續。結構資料從 CPU 幾何檢查，Web 浮點紋理讀回會截斷負法線與大於一的計數，實際 shader 行為由像素驗證。人工 F6 開啟 `tests/levels/road_flow_playground.tscn`，使用獨立雙入口、環路與三兵種資源，不改正式地形或波次。F5 經 Boot 預熱及主選單選圖後進入正式關卡；F6 可直接執行此獨立試驗場。截圖及原始測試 log 存 `.godot/`。

## 簡易敵人

正式 Soldier／Quickfeet／Heavy 的來源分別為 `assets/models/enemies/grunt.tscn`、`runner.tscn` 與 `brute.tscn`，保留模型、武器與配色。三者各有一個 MultiMesh、共用 `solid_color.gdshader`；Troop 的 GPU Model 引用離線烘焙的網格、支點與步態參數。Quickfeet／Heavy 由目前保存的來源場景直接烘焙，不重建原型；保留原 Walk 的 17 個線性插值關鍵影格、0.8／約 1.176 秒週期，以及 Quickfeet 3.0 播放倍率。模型動畫不改變既定路線或邏輯移速。模型說明與重建入口見 [模型說明](../assets/models/enemies/README.md)。

避讓採平滑阻尼，約 0.8 秒到位，鄰兵離開後保留側向位置，不回彈到中央；轉彎時仍忽略接觸。內建 grunt 使用 MultiMesh，兵種可指定匯入的 GLB／glTF／TSCN 模型、動畫與 PNG 圖示；匯入模型保留自己的材質與骨架。

main、9x9、11x11big 三張場景都包含 EnemyWave。入口圖準備完成後自動生成 64 隻紅衣步兵，每次 1 隻、間隔 0.2 秒，速度 2.5 世界單位／秒；抵達終點即 queue_free。右下角顯示生成／存活數，全數抵達後可按「生成 64 隻敵人」再次生成。Inspector 可修改 EnemyWave 的 enemy_count（預設 64）、batch_size（預設 1）、spawn_interval、速度、auto_start、兵種與起點；尾批不足 batch_size 時只生成剩餘數量。慢幀不會同幀補生多批，下一批從此次生成後重新等待間隔；間隔設 0 也至多每幀一批。null 兵種沿用 PortalMap，start_index=-1 使用目前 R 選取的起點。

小兵以原始逐格中心線行進；不再使用出生時的隨機偏移。EnemyMultiMesh 每 0.1 秒將小兵按 tile 分群，檢查同格與周圍八格，每格最多取 2 個代表者、固定 2 次迭代，讓重疊模型沿各自行進方向的左右法線分開。相同 pair 在一次迭代只處理一次；完全重疊時使用穩定 enemy_id 決定左右，避免依更新順序互推。目標間距為 0.36 格，最大顯示偏移為 0.22 格；每幀平滑更新模型位置與轉彎方向。

轉彎時忽略視覺接觸：模型朝向與移動方向差超過 5° 時，該敵人暫時不參與避讓，直行鄰居也不會被它推動；側向偏移維持原值，轉完再恢復。可調整 EnemyRenderConstants.VISUAL_TURN_TOLERANCE_DEGREES。

分離只修改 MultiMesh instance transform，不修改小兵 Node 的位置、速度、waypoints、抵達時間或固定行程保護。所有邏輯移動完成後，由 MultiMesh 統一提交顯示資料。沒有碰撞、停等或重新尋路。大量小兵無法在單格寬度內全部不重疊，本方法在固定預算下改善視覺穿插，不保證擁擠時完全分離。

每次分離最多檢查 9 × 2 × 2 × N = 36N 個候選，同格極端壓力測試為 4N；不排序、不列舉格內所有 pair，也不先全掃再挑最近者。分群、工作陣列與去重集合使用 O(N) 空間，hash 分群採一般 O(1) 查詢，因此整體 O(N)；同格人數增加不會導致 O(N²)。未生成敵人時停止逐幀處理。參數集中於 EnemyRenderConstants 的 VISUAL_* 常數，回歸入口為 `tests/enemies/enemy_visual_separation.tscn`。

各兵種／起點快取所選模式的機率表。先保留 `score - min_score < score_threshold` 的完整候選（等號排除；INF 停用門檻），Uniform 對每條保留候選給予 `1 / 候選數` 的機率；Softmax 計算 `p_i = exp(-(score_i - min_score) / route_temperature) / sum(weights)`。route_temperature 預設 4，越小越偏好低成本，設 INF 為等機率；等分候選的機率相同。soldier 預設 Uniform，quickfeet／heavy 預設 Softmax。每波以 `i / total`（i 從 0 開始）查找累積機率區間，固定各路線人數，再打亂出發順序；全域 enemy_id 不參與選路，相同計畫與總人數得到相同配額，預覽不影響實際分配。候選池有限，區塊內至多 4 個代表走法也分別計入候選權重。

每波開始時便固定所有待生成者的逐格路線與世界座標，之後修改地圖／評分只影響未來波次；重新建立計畫會重建對應機率表。敵人每幀只花移動距離走下一段，不做尋路。原三種模型依 GPU Model 各共用一個 MultiMeshInstance3D，每隻僅保留行程／位置 Node3D、相位與避讓資料，不建立逐隻 MeshInstance 或 AnimationPlayer。來源場景或選中動畫與 GPU Model 不符時，保留匯入場景的材質、Skeleton 與 AnimationPlayer，不繪製占位 grunt。網格均為單一 surface，UV／UV2 保存四肢分類與支點，烘焙工具不在執行時使用。

assets/shaders/solid_color.gdshader 共用腿／手臂擺動、起伏與側擺公式，步態參數離線寫入網格 CUSTOM0，粗糙度／反光寫入 CUSTOM1；全部引用同一份 solid_color.tres，不按兵種複製材質或 shader。Soldier 相位依實際距離推進、出生錯開、停止時回中立；Quickfeet／Heavy 依模擬時間 × 動畫倍率 × 移動 blend 推進，停止時凍結當前姿勢，與原 AnimationPlayer 相同。shader 對兩者的 16 個關鍵影格間隔重現線性插值，不直接換成理想正弦。各網格持有獨立緊密 slot、容量與末尾搬移；頭頂狀態仍維持全敵群的獨立順序。開波依模型人口預留容量；移動後提交 transform／custom data，不重建網格、動畫或導航。轉角以 `lerp_angle` 和 `1-exp(-turn_sharpness*delta)` 平滑轉向，不改變既定路線與速度。Inspector 的 EnemyWave.turn_sharpness 越大轉得越快。

共用預設參數集中在 `EnemyConstants`，其他 script 可直接使用 `EnemyConstants.MOVE_SPEED` 等值，不需 preload。波次數量／批次／間隔／速度／轉向速度仍可由 EnemyWave Inspector 覆寫；步幅、擺幅與起伏等顯示預設集中在 EnemyRenderConstants。這是編譯時常數，修改後重新執行生效。


隨機分配方式與兵種下拉選單已移除。每個兵種可在 Troop Resource 的 **Route Selection** 設定 **Uniform** 或 **Softmax**，已預約行程保持固定；程式也可修改該資源：

```gdscript
TroopCatalog.find("soldier").route_selection = Troop.RouteSelection.UNIFORM
```

Uniform 忽略 temperature，對通過門檻的有限完整候選給予相同機率。每波固定配額：三條 Uniform 路線、五隻敵人時，i / total 為 0、0.2、0.4、0.6、0.8，分配為 2、2、1 隻，再打亂出發順序。Softmax 用相同分配方式對應加權 CDF；機率邊界屬於下一個非零區間。threshold=0 時都沒有合格路線。

`controller.allocate_route_for(profile, index, total, start_index=0)` 確保計畫存在，再依波內 index / total 分配完整候選。`next_route_for(profile, seed, start_index=0)` 保留為探查／預覽抽樣 API，波次不使用它。`sample_for(profile, seed, start_index=0)` 使用同一機率表；第四參數 route_index 可直接檢視指定候選（不抽樣）。回傳 selection_probability 可查看該條的選上機率，計畫的 route_selection、route_probabilities 與 route_temperature 提供整個池的設定。所有路線仍來自完整雙向入口圖的 Dijkstra 結果。

測試：tests/enemies/enemies.tscn 驗證完整行程、移動／刪除、波次與多起點，以及固定配額、打亂出發順序。tests/navigation/route_distribution.tscn 驗證數值穩定、負分、極端分數、threshold 邊界、temperature 快取失效、出生前固定行程、三路五兵 2／2／1 配額與兩種模式的波次分配；可用 tools/web/verify_enemy_web.cjs --distribution 驗證 Windows／Web。當次輸出放在 `.godot/test-results/navigation/`。

`tests/enemies/enemy_multimesh.tscn` 驗證容量成長、slot 搬移、外部刪除、距離步態、平滑轉向與幀率一致性；GPU buffer 讀回需實際顯示裝置。`tests/enemies/enemy_walk_render.tscn` 在實際 Compatibility 繪製兩種姿勢，檢查配色與畫面差異；Web 對照使用 `tools/web/verify_enemy_web.cjs --walk-render`。

## 敵人頭頂狀態

頭頂狀態使用 `scripts/enemies/presentation/enemy_status_overlay.gd`，整批敵人共用一個 CanvasLayer／Control 及單一 MultiMeshInstance2D，沒有逐隻 UI 節點；位置跟隨模型 MultiMesh 的避讓後位置，不讀回 GPU buffer。每幀依原先逐隻、背景到填色到圖示的順序，將可見矩形寫入可重用 PackedFloat32Array，整批提交一次；容量按倍數成長，以 visible_instance_count 排除舊資料。每幀成本仍為 O(敵人數＋效果圖示數)，不代表位置投影與資料填寫已移到 GPU。敵人全數離場後立即清空可見 instance、釋放圖示快取並停止更新；同幀多次移除只排程一次顯示刷新，避免逐次重建整批。

- 一般、受傷及 Boss 均不提交頭頂生命值條。護盾大於 0 時才顯示淺藍護盾條，以 `shield / max_shield` 表示剩餘量；護盾傷害／增加機制、技能與效果圖示不變。
- `enemy.skill_progress` 預設 -1，隱藏下方黃色技能條；設為 0～1 顯示進度，設回 -1 隱藏。僅提供顯示資料，沒有額外實作敵人技能。
- `enemy.set_effect_icon(id, texture)` 新增／更新頭頂效果圖示；同 id 不重複、依加入順序橫向排列，傳入 null 移除。SlowEffect 的 `icon` 使用 `assets/sprites/effects/slowness.png`，圖示跟隨合併後的最強減速，較弱命中只延長時間、不覆寫圖示，合併狀態到期移除；可在資源中換成自製 PNG。自訂效果負責在自身開始／結束時更新圖示。
- 狀態圖示使用透明底的 14px 符號，依敵人相位輕微上下浮動。護盾與技能條的尺寸、顏色與邊框集中在 `scenes/enemies/components/enemy_status_appearance.tscn` 的節點與樣式；批次 renderer 讀取單一範本，維持共用 overlay。條與圖示使用固定螢幕像素尺寸，跟隨攝影機縮放／平移後的頭頂座標；overlay 在暫停時仍重新投影凍結的頭頂世界座標，因此鏡頭移動不會讓護盾、技能與圖示留在舊位置。不接收滑鼠事件，不影響卡片放置。

圖集與 instance 提交分別位於同目錄的 enemy_status_atlas／enemy_status_batch 模組。材質使用 `assets/shaders/enemy_status.gdshader`，每個 instance 保存顏色及圖集像素範圍；護盾、技能填色共用白色像素，效果圖示共用帶邊緣延伸的動態圖集。圖集擴大保留既有像素座標，僅新增圖片時上傳。靜態 Texture2D 首次使用時快取；不逐幀擷取動畫、ViewportTexture 或同一圖片物件的內容更新。

非空批次提交 `MultiMesh.buffer` 後必須對 MultiMeshInstance2D 呼叫 `queue_redraw()`，刷新 canvas 繪製命令的裁切範圍；只更新 instance buffer 可能沿用舊範圍，造成最初在畫面邊緣外、仍落在 64px 預留區的狀態，於相機平移／縮放回畫面內後持續被裁掉。仍維持單一批次與一次 buffer 上傳，不以逐隻 UI 或切換整層可見性修復。

外觀範本在顯示層建立時讀取，執行期間變更需重建顯示層。目前的無圓角／陰影／斜切 StyleBoxFlat 由 shader 解析繪製，避免分數縮放下的二次過濾；其他 StyleBox 由暫時 SubViewport 一次烘焙，之後釋放該 viewport。烘焙樣式縮放時可能產生紋理過濾差異，headless 不驗證其像素。

驗證場景 `tests/enemies/enemy_status.tscn` 同時驗證沒有血條且護盾、技能與效果圖示保留；對照 tests/fixtures 的舊版繪製，檢查分散／重疊像素、不同圖示、圖集及 buffer 成長、移除與空批次重用。另將整批狀態分別置於左／右／上／下畫面外的預留區，再平移相機並縮放回中央，以實際像素確認四類狀態重新顯示。畫面寫入 `.godot/test-results/enemies/enemy_status.png` 與 `status_reentry_0～3.png`，Web 驗證使用 `tools/web/verify_enemy_web.cjs --status`。一次性效能場景已清除，過去的量測結論見 [歷史摘要](../reports/performance_2026-10-20.md)。

## 防禦塔與地塊參數

準備期由 `CardPlacement` 成功提交的新建造，交給 `build_history.gd` 保存當回合交易。頂列回轉箭頭與 Ctrl+Z 由同一守衛執行逐筆撤回，返還原卡，還原地形、道路接點、占格與事件卡批次獎勵；不改商店餘額。本回合只要有建造或塔升級就會顯示撤回入口。撤回升級會保留原塔、退回原牌並還原上個等級。開戰／離場清空，商店、暫停、事件或轉場鎖定時不可執行。開波時才登記首次參戰的塔並鎖定達標塔種。`tests/levels/build_undo.tscn` 驗證卡牌／地形還原、事件收益及回合邊界。

TowerMap 的放置／移除 API 供卡牌與遊戲系統呼叫；未選牌時右鍵不修改塔。早期原型的「右鍵道路放哨塔、再次右鍵移除」工具預設停用，僅隔離測試明確啟用 `manual_input_allowed` 才可使用。防禦塔是障礙，整個 footprint 會從尋路快照排除，放置／移除後重建共用入口圖及各兵種路線池；底下的實體地塊與參數仍保留，移除後恢復通行。F1 顯示的有效路線與下一波敵人都會繞過塔，不能以低成本 evaluation 穿過障礙。

放置前對候選快照執行一次 BFS，確認所有起點仍可抵達終點；同時檢查完整 footprint 的地塊、重疊與起終點保護。若會封死道路便拒絕，沒有先提交再回復的中間狀態。已選定行程的待生成／存活敵人會保護尚未經過的路段，建造不能截斷這些行程；敵人走過且不再被其他敵人保留的格子可建造。拒絕原因顯示在介面。主場景的單格寬橋可以先補道路，或在本波結束後用跨橋卡一起放置塔與繞路。

`TowerDefinition` 是共用塔種 Resource，`DefenseTower` 是可繼承的實例基底，`TowerMap` 管理放置、佔格與影響提交。`assets/data/towers/sentry.tres` 定義哨塔，`scenes/towers/sentry.tscn` 繼承共用 tower.tscn。模型取自原型 art/towers/skybridge_towers.gd 的木架弩哨塔，由 tools/assets/build_tower.gd 離線烘焙成固定底座與可瞄準弩機兩份共用 mesh（各一個 surface，合計 265 三角形），正式執行不需原型。

哨塔占一格，攻擊區域引用 `assets/data/towers/ranges/sentry_forward.tres`，形狀以目前 offsets 為準，可直接在 Inspector 修改。最初設計圖的 3×5 格（X=-1..1、Z=-3..1）僅保留在獨立回歸範例，不能據此還原使用者修改的資料。其他血量、傷害、冷卻與威脅以目前 sentry.tres 為準。使用帶漸淡短拖尾的高速灰色箭矢，命中才扣血。可在 sentry.tres Inspector 調整塔種數值，實例的 attack_radius／threat setter 仍會更新影響；attack_radius 僅在 attack_area 空引用時提供圓形範圍。新增塔種時建立自己的 TowerDefinition 與繼承塔場景，再設定 TowerMap.tower_scene，或使用 `place_tower(cell, custom_scene)`；多格 footprint 沿用相同佔格／驗證流程，不需複製管理器。共同預設值直接使用 TowerConstants，不需 preload。按 F2 後指向地塊，可查看鄰塔數與威脅值。

- `tile.num_towers_around`：周圍上下左右與對角共八格的塔數，不含本格的塔。
- `tile.threat`：所有攻擊區域包含本格的塔之 threat 加總（不額外擴張投射物的範圍傷害外溢）。自訂 TowerAttackArea 對 offsets 去重後依 rotation_steps 轉向；attack_area 空引用則使用圓形距離 `dx²+dy² <= radius²`，含本格與半徑邊界，半徑 3 仍覆蓋 29 格。

TowerAttackArea 資源可在 Godot Inspector 編輯 offsets，Sentry 預設資源與例圖見 [ranges/README.md](../assets/data/towers/ranges/README.md)。放置時 `scenes/cards/components/card_preview.tscn` 的 Ground 顯示卡片地塊，AttackArea 以與單位檢視共用的綠色半透明連續色面與聯集外輪廓顯示完整攻擊範圍（包含空地），圓形為圓盤，內部不畫格線；使用 `scripts/towers/range_appearance.gd` 共用 FILL／EDGE／BORDER_WIDTH（0.025 格），只統一風格，不更改各塔的格域／圓形或選敵規則；Preview 的 valid_color／invalid_color／range_fill_color／range_border_color 可調整外觀。預覽與實際塔都經 TowerDefinition.effective_attack_cells 並傳入 TowerBodyGeometry 的局部塔體快照，不在每幀重建 mesh。二十份基礎版與兵營的來源、外觀、砲口及三層預覽見 [塔體與預覽](tower_visuals_and_preview.md)。

重疊塔會相加；移除、修改範圍／威脅值會更新影響。僅修改暫緩地塊時發出參數顯示通知，不使現有路線成本快取失效。每次只處理前後範圍格子聯集與八鄰格，整批更新僅發出一次成本失效通知，不重建道路幾何。空格也保留稀疏覆蓋資料，因此之後新增道路時立即繼承數值。已經為本波固定的敵人行程保持不變。

soldier 的 evaluation(tile) 仍回傳 1；塔的威脅資料與實際攻擊互相獨立。自訂兵種若要評估塔威脅，可使用 `1.0 + risk_weight * tile.threat`，或讀取 `tile.num_towers_around`；不會自動修改 damage_per_second。

`tests/combat/towers.tscn` 驗證圓形邊界、八鄰域、自格排除、影響疊加、移除、範圍／威脅調整、新道路繼承、明確啟用的右鍵工具、每次一次通知，以及既有行程不變。`tests/levels/tower_pointer_input.tscn` 經正式 LevelSession 與相機的 deferred 滑鼠點擊路徑驗證未選牌時右鍵不改塔，且仍可旋轉塔牌、取消法術及拖曳轉視角。`tests/combat/tower_obstacles.tscn` 驗證單格／多格障礙、繞行、移除恢復、參數保留、多起點、封路拒絕及待生成／存活敵人保護。Windows／Web 一致性可用 `tools/web/verify_enemy_web.cjs --towers --tower-obstacles` 比對。

## 攻擊與效果

### 戰場單位檢視

正式關卡共用 `scenes/levels/unit_inspection.tscn`。LevelSession 持有一個 UnitInspection，分離 unit_pick（只在點擊掃描模型）、unit_inspection_data（即時實例數值的純呈現）及 unit_range（單個選取 mesh）。左鍵點塔／敵人直接切換，點空白取消；有選取時第一個 Esc 先取消，沒有選取才進入原暫停。鏡頭拖曳不觸發選取，按鈕、卡牌與資訊面板由 GUI 先消耗事件；持牌、拖牌、開店、入口／遺物選擇、載入／轉場與教學 PRACTICE 前停用，避免干擾原教學及放置。戰鬥中可選敵人，不暫停、不改路線／攻擊。暫停時隱藏面板／標記，恢復顯示；結算、塔死亡、抵達及非死亡 tree_exiting 清除；選中敵人死亡則保存兵種及純數值快照、解除 Node 參照，在原面板保留 0 HP 與「已擊殺」，直到切換或取消選取。

既有單位沒有 PhysicsBody，因此以相機 ray 與可見 MeshInstance3D 的局部 AABB 交點求最近正向深度，跨塔與敵人統一比較；不按字典順序、不加碰撞或逐幀人口掃描。EnemyMultiMesh.inspection_parts 提供與 GPU／場景顯示一致的 pose yaw、避讓偏移、模型 adjustment／imported transform 與 mesh bounds；純 CPU 查詢，不回讀 GPU buffer。這是模型包圍盒拾取，沒有逐三角形／逐像素精確遮擋判定。

塔資訊取目前 damage × attack.damage_multiplier、attack_interval、level、range_multiplier、有效 relic_effects；兵營改讀當局 deployment 士兵傷害／間隔／接戰距離、數量／生命／重生，不顯示無意義的塔攻速 0。敵人顯示當局 health／max_health、shield、base_damage／damage_reduction 實例快照與兵種現有圖示／類型／簡短描述；盾衛去掉選敵排序細節，已有減傷描述時不重複追加百分比；Boss 提醒抵達即敗，不顯示選路權重。只為目前選取計算小型數值 signature，改變時才寫文字／血條，不重建整個 UI。

舷炮 gun_lines 優先使用每根實際砲口／方向、gun_reach × range_multiplier 與 gun_half_width 的膠囊聯集，包含圓形端點；隨砲口位置或朝向更新，沿用右側限制裁切。其餘非連續攻擊使用塔目前 attack_offsets，加上實際 anchor 或 departure 巡邏格；VolleyAttack.circular_range 使用 combat_origin 及 attack_radius × range_multiplier 的連續橢圓投影，與實際格子尺寸／地圖變換一致。crew_concentration 依當前局部右半平面裁切，不能以完整圓冒充有效範圍；自訂直線／側舷格域只畫聯集外框與 16% 綠色面。兵營將每名士兵 home_position 的 engage_radius 圓與 BarracksSystem.path 可達道路相交，有 sharpshooter 時另畫每名存活士兵當下的遠程範圍。AOE 爆炸半徑在文字說明，沒有在塔底畫出誤導的固定爆炸落點。選取底部金色細標記使用完整塔 footprint；敵人只顯示隨實際避讓位置移動的小圈。範圍 signature 改變才重建，移動敵人只更新標記 transform。

面板共用 Light／Medium 字體、圖示調色與半透明淺紙膠囊背景；最大寬 540px、標題 17px、圖示 18px，內距 28／9px，行距 4px，敵人類型併名稱旁，省略關閉提示、塔類型及可由圖形辨認的射程／traits 說明，0.18 實際秒淡入／淡出；準備期優先在手牌右側維持低位，放不下才上移避讓，戰鬥收牌後回到底部中央；正式關卡停用舊的塔旁 TowerHover 泡泡，工具場景保留。支援語言／viewport 改變。專項入口 `godot --path . --script res://tests/levels/unit_inspection.gd`，可加 `--headless`；實際截圖在 `.godot/test-results/levels/inspection_*.png`。

### 攻擊策略與命中

在 `assets/data/towers/sentry.tres` 的 Combat 設定 max_health、default_damage、attack_interval、attack，以及 aim_pivot_path、muzzle_path（相對模型根節點）；無發射點標記時才使用 muzzle_offset。瞄準只旋轉 AimPivot，底座保持固定；ArrowRelease 標記位於箭尖，光束與投射物均從該處發射。格形攻擊區域以塔 anchor 加上 footprint 幾何偏移與敵人所在格座標判定整格覆蓋，規則和 threat／預覽一致；attack_area 可引用可編輯的 TowerAttackArea `.tres`，offsets 使用 Vector2i(X,Z)，(0,0) 為塔中心，(0,-1) 為模型前方一格。可建立直線、L 型、有缺口或不連續範圍；空清單屬錯誤，不偷偷回退圓形。attack_area 空引用才使用 attack_radius 圓形；自訂形狀不再被半徑裁切。不使用模型中心的世界距離，也不做障礙遮擋判定。每幀持續瞄準最近格的敵人（等距挑 enemy_id 較小者），冷卻時也平滑轉向。圓形範圍保留射程＋1 格的預瞄，且不擴大實際射程；自訂範圍只在覆蓋格中選取目標，避免範圍外更近的敵人搶走射擊機會。無目標時保持最後方向。首次攻擊或換目標若尚未對準，會等誤差小於 3° 才開火，不會在發射時瞬間轉向。轉向速度、容許角度及預瞄格數集中在 TowerConstants 的 AIM_TURN_SPEED、AIM_TOLERANCE、AIM_LOOKAHEAD_TILES。塔實例各自複製攻擊 Resource，可在程式修改 damage、attack_interval、attack.effects 等，不影響同種其他塔。

- `ArrowAttack`：快速單體箭矢，只追蹤原先鎖定者，抵達後扣血；目標已死亡或抵達終點時飛至最後位置後消失，不轉移目標或造成範圍傷害。sentry_arrow.tres 可調 speed（世界單位／秒，預設 24）、arrow_length／arrow_width、trail_length／trail_width／color。
- `BeamAttack`：立即對目標扣血，再顯示短暫灰色軌跡。sentry_beam.tres 可調 trail_duration／trail_width／color。
- `ProjectileAttack`：飛向發射時鎖定的落點格；經 flight_time 後對該格周圍 splash_radius 內**當時仍在場**的敵人結算。0 半徑代表落點一格。可調拋物線高度與外觀大小。範例為 attacks/explosive_projectile.tres，預設 0.6 秒、1.5 格半徑並附減速效果；將塔的 Attack 指向此資源即可使用。
- `HitEffect`：覆寫 apply(target, source, damage) 新增命中效果。一般同類效果不疊加（Phase 3 冰霜為獨立可堆疊種類），以最佳強度及最長剩餘時間合併成一份狀態，不加總強度或時間；不同效果種類可各自存在。內建 SlowEffect 可設定 speed_multiplier／duration，倍率越低越強：合併時倍率取 min、時間取 max(既有剩餘時間, 新 duration)。例如 0.4 倍速剩 1 秒遇到 0.8 倍速持續 3 秒，合併為 0.4 倍速持續 3 秒，期間不退回 0.8；已經過的時間不重新補滿。效果在基本傷害後套用，死亡者不再套用狀態。未來新增同類狀態也須遵循此規則，並自行定義最佳強度的比較方式。

攻擊發射時保存當次傷害與效果數值；塔被移除後，已發射投射物仍會命中。`DefenseTower.damage_against(target)` 可覆寫特定傷害規則；其他發射機制可繼承 TowerAttack.fire()。Attack 留空時只當障礙塔。塔／敵人透過 take_damage(amount) 扣血；塔死亡會釋放障礙並更新地圖。敵人死亡立即退出 Wave 與 MultiMesh，killed 與到達終點的 completed 分別計數；全數死亡也能結束波次，目前敵人不會反擊塔。

每張地圖只有一個 CombatSystem，在敵人移動後建立一次地塊索引，再讓冷卻完成的塔查詢覆蓋格；覆蓋偏移與命中查表依實例快取，半徑／方向／範圍 Resource 改變才失效。沒有逐塔掃描整張地圖、RayCast、PhysicsBody 或逐發 Timer。軌跡與投射物標記合併為一個 unshaded 透明 mesh，支援 Compatibility／Web。AOE 命中與敵人死亡改用可編輯且會回收的圓環／低多邊形碎片場景：死亡半徑 0.35 格、0.3 秒，AOE 視覺半徑為傷害半徑的 0.65 倍、0.4 秒，造型參考 card-tower-defense；實際傷害、死亡與波次結算不受特效影響。場景與參數見 [scenes/effects/README.md](../scenes/effects/README.md)。這是輕量固定落點投射物，沒有物理碰撞或自動追蹤。

規則回歸入口為 `tests/combat/combat.tscn`；`tests/combat/combat_preview.tscn` 驗證兩種攻擊的實際繪製。Web 工具為 `tools/web/verify_enemy_web.cjs --combat`。

## 入口圖

Add 模式兵種共用正成本候選探索，再以原始 evaluation 加總與套用 threshold。搜尋成本與最終評分分開處理；Max／Min 模式見 Phase 4，勿套普通池的完整性假設。

四方向且模型接口相接才算道路邊；石地與斜角不連通。每四格完整形成 2×2 方圈時，視為可換道的填滿面。無洞的連續寬區直接合併成一筆區段資料；有洞的寬區則沿掃描線在分開／匯合處切分，1 對 1 相接的區段持續合併，不因寬度變化切成多個矩形。

節點放在寬區與細路的接合處、區段共享開口、真正的外部岔點、端點。起終點位於寬區內時也保留其位置。開口保留完整格子範圍，標記只選一個代表點。外部無分岔走廊壓成一條 edge，平行道路與閉環保留。

同一寬區的入口以 `region.nodes` 表示互通關係，不建立中央實體岔點。拓撲驗證仍使用沒有座標的區段 incidence vertex；`stats.cycles` 指填面空間的獨立環，不包含局部路線配對產生的組合。

每個區塊用填滿面的邊建立局部道路，不把區塊外的相鄰細路混入。依兵種成本執行 Dijkstra；同區各格成本相同時使用 BFS 快速路徑。共享正向／反向距離表還原全部最低成本 DAG，不逐條列舉；成本相同但步數不同的走法也保留。計數超過 64-bit 正整數範圍時只將顯示數字標為下限，實際 DAG 不截斷。

F1 顯示本波各兵種完整行程，並以深色圓點與 V0、V1… 編號顯示目前 graph.nodes 的全部入口圖 vertex，包含起終點及未被當波路線使用的節點；不顯示區域填色。編號是目前圖的 node.id，重建後可能改變。標記範本位於 scenes/navigation/components/vertex_marker.tscn，可調整圓點、字級與外框；文字朝向相機，無碰撞或輸入。節點獨立依 graph_changed 失效並延後合併更新，F1 關閉時不建立／重建標記，也不逐幀重建。戰鬥期間路線仍顯示已固定行程，節點則顯示目前路網；關閉 F1 同時隱藏兩者。F2 的資料定義見上方除錯介面。

放置時只更新至多五格的模型。首次完整建立入口圖與路線；之後先用 RoadEditGuard 檢查新增地塊。孤島、單一接點的死路與封閉支環會保留原圖／路線池；只有新道路連接到有效路網的兩個不同位置才以最新快照完整重建，同幀多次修改合併一次。使用整數座標與連接遮罩的 packed arrays，原生端判斷雙向連接；不傳每格 Dictionary 鄰接表。除錯圖層各使用一個 mesh，沒有逐格繪圖物件。

RoadEditGuard 在完整建圖後，以迭代 Tarjan 建立 block-cut forest，找出連接所有起終點的區塊；非有效區塊依單一接點歸併。新增只需四鄰格查詢與並查集合併，攤銷接近常數時間；累積的死路一旦接回另一處就觸發更新，不因形成小環而誤判。刪除／搬動起終點及直接改 GridMap 的工具仍應明確呼叫 rebuild()。回歸入口為 `tests/navigation/dead_end_edits.tscn`。

新增地塊只存在本次遊戲中。建圖與路線池建立同步執行。局部最短路以目前入口代表地塊為兩端，不是整個開口任意位置的最短距離。全域連線將途中遇到其他入口的路線拆開，避免漏記節點訪問；只有不經過其他節點的局部最低成本走法才作為單條全域連線。區塊內原有的完整配對資料仍保留供驗證。原生探索來源未限制區塊重訪或跨區段地塊重用；正式候選在完整展開後去環，最終行程不重踩格子。

完整入口圖保留雙向選項，不設定 rank，也不封鎖共用必經道路。每次搜尋成本為 `原始成本 + overlap_penalty × edge.length × 探索使用次數`，正反向的同一條實體道路共享懲罰，仍保留各自的原始成本。平行道路保持分開。搜尋使用正成本 Dijkstra，因此每條產生的節點路線都不重複 vertex；方向聯集可以有環，不能把其出邊重新任意串接成路線。

第一條是不加懲罰的正成本最佳路線，後續候選以道路使用懲罰分散探索，去除相同 edge 序列。此階段固定使用 INF，不依原始 evaluation 門檻篩選。重複的候選也會增加探索懲罰，以繼續尋找其他選項；這不是實際敵人流量，不會改變最終路線評分。最多 search_budget 次搜尋（1～256，預設 64），或連續 8 次沒有新增路線便結束一般搜尋，並觸發一輪未探索道路的中繼補路。超過 threshold 的一次結果不代表其他有效路線不存在；此方法不窮舉，也不保證收齊所有可用路線。soldier 的 threshold=INF，停用成本門檻；quickfeet／heavy 則在有限候選池套用原始評分門檻 25。搜尋仍受工作預算限制，threshold=0 不保留路線。

連續 8 次未新增時，將一般探索次數為 0 的實體道路作為中繼 edge，各方向分別嘗試起點 → edge.from → edge.to → 終點。先共用起點正向與終點反向最短距離表；兩段無重複節點時直接拼接，有衝突時分別固定前段／後段，封鎖其節點後重搜另一段，取較低原始成本的合法結果。這是有限修補，不保證找齊全部 simple path 或每條必經 edge 的全域最優解。補路只執行一輪，路線仍去重；不是對未探索道路打折。64 次預算只限制原先的懲罰搜尋，額外補路可能增加計算與路線池大小。只有耗盡預算而未達連續 8 次停滯時不觸發。回歸入口為 `tests/navigation/waypoint_routes.tscn`。

每次進入某格才計算成本，起始格免費，入口不重複計費，正反向成本分別計算。成本／兵種設定改變使對應全部起點的計畫失效；實際重建地圖時清除全部；跳過的死路新增保留現有快取與機率表。區塊內同探索成本走法在建池時有限抽樣，完成後先對完整逐格路徑去環、重建資料，再去重與評分。敵人生成器依兵種的 Uniform／Softmax 設定分配保留的完整候選；不保證所有可能的逐格行程均勻分布。

### 多起點

`PortalMap.start_paths` 設定起點標記的 NodePath 陣列，預設只有 `../Start`。`11x11big.tscn` 已設定 `../Start` 與 `../Start2`；第二個起點位於原起點沿 −Z 方向 5 格，另補上 5 格道路連接既有路網。兩者使用同一份實體入口圖與終點，各有自己的路線池與計畫快取。獨立地圖可用 R 切換下一波使用的起點；開波後 F1 保留已固定行程。關卡模式依各出生群組指定的入口同時顯示全部兵種，不以 R 篩選路徑。

```gdscript
# start_index 從 0 開始；先為該兵種／起點取得計畫，再抽取行程。
var plan = controller.plan_for(profile, 1)
var route = controller.sample_for(profile, enemy_id, 1)
```

省略 start_index 時使用第一個起點，保留原有呼叫方式；`sample_route(seed)` 則從目前選取的起點出發。所有兵種共用實體圖，每兵種 evaluation 分數陣列跨起點共用；幾何代表池依搜尋設定與起點共用，各兵種另有正成本探索與原始評分篩選快取。兵種或地塊資料變更會使對應全部起點計畫失效。

所有起點作為額外 terminal 傳入原生入口圖建構器，走廊中段、寬區與共享窗口中的起點也會保留為明確節點，避免建塔後鄰接度改變而消失。起點須在未被障礙佔用的道路上；每個來源仍持有自己的計畫及機率表。

## Tile 參數與兵種評分

`scripts/map/tile/tile_parameters.gd` 是每格獨立的 Resource 資料紀錄，包含 terrain_id、movement_multiplier、damage_per_second、cover、num_towers_around、threat，以及 set_parameter/get_parameter 的擴充欄位。集中由`scripts/map/tile/tile_parameter_store.gd` 以座標維護，不新增逐格 Node。暫緩建圖的死路地塊仍立即建立資料；all_tiles() 供 F2 查看所有實體地塊，ordered 僅對應目前原生圖的成本欄位。重建入口圖會保留仍存在地塊的參數；目前屬於遊戲執行期間的資料，沒有新增存檔格式。

兩者的數量與責任不同：**每格一份 tile_parameters；每張地圖一份 tile_parameter_store**。前者只描述該格的資料並在修改後通知；後者保存「座標 → 該格資料」，同步新增／移除的地塊，並依兵種 evaluation 產生成本陣列、快取及處理失效。兵種的 evaluation 收到的是單格 tile_parameters。store 本身不尋路。

`Troop` 是全兵種共用的 Resource，每個兵種各有一個 `.tres`，透過每格基本成本與各地塊權重設定 evaluation；實際小兵使用共用 Enemy 移動節點。每個 Resource 保存 max_health、speed_multiplier、evaluation(tile)、score_threshold、route_temperature、search_budget 等設定。當前 health、行程與移動位置保存在單隻 Enemy，不放進共用 Resource。

各兵種的 HP、護盾、速度倍率、尋路權重與 threshold 請直接查看 `assets/data/troops/*.tres`；這些值可由 Inspector 編輯，文件不重複固定一份平衡表。

兵種為 `assets/data/troops/*.tres`，可在 Inspector 新增、修改、刪除；資料與模型匯入說明見 `assets/data/troops/README.md`。`TroopCatalog.all()` 自動發現目錄及子目錄中的資源，`find(id)` 取得共用設定。波次編輯器用資源身分辨識兵種，選單及時間軸顯示各自 icon；不再以 GDScript 類別區分。速度乘上 EnemyWave.move_speed，基準為 2.5，各兵種的實際速度為基準乘上其資源中的速度倍率。開波時固定當波血量、速度與完整路線。關卡儲存 Troop Path，移除兵種後仍可開啟關卡修正群組，缺少兵種的波次不會開始。

關卡依波次 Resource 設定兵種，F1 同時顯示本波所有兵種，不再顯示兵種下拉選單。也可直接設定 EnemyWave.troop；null 沿用 PortalMap。各兵種使用自己的 route_selection（Soldier 與新六兵基準 Uniform，Quickfeet／Heavy 基準 Softmax）對保留候選建立配額；Uniform 等機率，Softmax 使用 route_temperature（預設 4）。soldier 的 INF 僅代表不依長短排除候選，Softmax 仍會偏好較短者；它不代表窮舉全圖所有路線。

### 統一搜尋與評分

一般 Cost 兵種只需覆寫 evaluation；Phase 4 的硬性資格另走專屬候選。沒有 scoring_mode、shuffle_candidates 或額外的成本轉換覆寫。

1. 共用以長度探索的有限節點路線池；依相同 search_budget／overlap_penalty 與起點重用幾何代表資料。
2. 取得全圖原始分數陣列。如果最低分 m ≤ 0，搜尋成本設為 `evaluation + (1 - m)`；否則保留原正成本。這個共同平移保留地塊之間的偏好順序，讓所有搜尋成本為正。以此加入兵種偏好候選；若全部搜尋成本已為 1，直接重用中性池，避免重跑相同搜尋。
3. 每個節點路線抽至多 4 個區塊內同探索成本走法。原生 candidate_walk_core 在建池時以堆疊與密集格子索引表做 O(L) 去環：遇到仍在堆疊中的格子，移除其後繞回的部分；每格最多推入與移除一次。重建 cells／length／nodes／edges、indices 與連續 ranges，分段涵蓋相鄰 vertex 間實際保留的格子。相同分段使用相同 ID；原生 edge ID 可能因剪接失效，因此正式候選分段 ID 屬於各候選池／計畫，不能拿去索引原生 choice_edges。相同原始樣本先避免重做去環，所有不同原始樣本仍在去環後按完整路徑重新去重，不列舉全部走法。
4. 對每個去環後的完整候選重新加總原始 evaluation，起始格不計費；探索來源的 score／best_score 不保留作為正式行程分數。soldier 為總步數，quickfeet 為總 threat，heavy 為負總 threat。
5. 計算池內 min_score，僅保留 `score - min_score < score_threshold`，等號排除；INF 停用硬篩選。保留者依 route_selection 採 Uniform 等機率或穩定 Softmax 計算機率，以波內序號 / 總數決定路線配額，再打亂出發順序。

平移只用於搜尋，會影響不同長度候選的探索次序，不能保證與原始總分有相同排序；最終評分與 threshold 一律使用未轉換的分數。此方法處理正／零／負值，拒絕 NaN／無限地塊評分。這是有限候選中的最佳分數，不保證全圖最優 simple path，也不保證保留所有同分逐格走法。search_budget 限制搜尋次數，不是路線數 K；有限代表數由 EnemyConstants.CANDIDATE_LOCAL_SAMPLES 控制。

候選運算透過 RoadRoutePlanner.candidate_representatives 整批執行：直接在 C++ 以格子整數 ID 抽取有限局部走法，對原始樣本去重，再去環並重建分段，最後才一次轉成腳本使用的 packed buffers。密集索引 scratch 跨樣本重用，只重設走過的格子，不為每條路線清空整張地圖。分段登錄仍由各幾何池／兵種計畫持有，保持先出現者的 ID 與候選順序。

search_costs 在原生端驗證及轉換正成本；rank_candidates 合併中性／偏好候選、保留第一個相同完整行程、加總原始 signed 分數、執行嚴格門檻及穩定 Uniform／Softmax。route_distribution.build 為原生機率表的薄介接，seeded 隨機抽樣仍用原 Godot RNG；批次配額索引在 C++ 以相同 index / total 與 CDF 上界規則計算。快取、失效、兵種 Resource、波次規則及快照生命週期仍由 GDScript 協調；不增加敵人移動工作。純 GDScript 去環參考移到 tests/fixtures/candidate_walk_reference.gd（保留 UID），只供獨立對照，不作執行期備援。

正式 `PortalMap.plan_for(profile, origin)` 回傳輕量摘要（分數、候選數、機率、門檻及探索診斷）；不含最終候選的 active_nodes／used_edges／steps／directions。原生來源的同名欄位也不混入正式摘要，避免顯示去環前的資料。需要上述除錯聯集時呼叫 `debug_summary_for`，第一次掃描保留候選建立並快取，後續回傳防修改副本；計畫失效時一併清除。`debug_graph_for` 的加權分段圖仍獨立按需建立。F1 依當波完整行程畫線，不要求這份除錯摘要，因此一般遊戲與 F1 不為摘要聯集增加建池工作。

`PortalMap.prepare_route_batch(profile, total, origin)` 每個兵種／入口只檢查與準備一次計畫，再以既有 CDF 對全部 `index / total` 批次分配，回傳 routes 與 pool_size；不改候選順序、分數、Uniform／Softmax 或門檻語意。公開單筆 `allocate_route_for` 仍維持原本的準備檢查，供探查及單筆呼叫使用。批次相同候選只建立一次獨立於計畫快取的路線快照，再給每名敵人各自的 Dictionary；其中 packed 路線 buffers 約定唯讀，不能直接修改共用路線。

`WaveSpawnSchedule.build` 先跨同兵種／入口的所有群組計算總配額，批次準備各來源，再按原 group 的出生刻度與洗牌規則產生排程。route_waypoints 在該次 build 中以完整 cells 作 key，同一條實體路線只轉換一次世界座標，亦可由不同兵種共用。快取僅存在該次呼叫，下一次預覽／開波重新捕捉地圖 transform，不能回寫或重用先前波次的座標資料；獨立場景的 legacy 開波與預覽也使用批次配額。排程快照保存共用唯讀 points，Enemy 只共用該 buffers，各自改變 _next、位置與狀態；對外一般 `Enemy.follow` 仍防禦性複製輸入，只有內部排程明確使用 shared_snapshot。移動與傷害流程不新增建表、轉換或去環。

回歸入口 `tests/navigation/route_batch.gd` 驗證除錯摘要延後建立與失效、256 名批次與單筆結果一致、跨群組一次準備、座標快照共用／變換更新、當波分數隔離、外部輸入防禦複製、獨立移動進度及預覽不消耗亂數。
去環、重建分段、評分與機率表只在候選池／計畫失效時執行並快取，sample／allocate 與敵人移動不呼叫去環。summary 的 normalization_us／loop_erased_routes／loop_erased_steps／raw_samples 描述該計畫所用幾何與兵種代表的建池工作（共用池的工作可能已由其他計畫快取），不是每次快取查詢的耗時。去環後不同來源可能合併，候選數、最佳原始分數與配額可因此改變；不保留繞圈來累加負分。

回歸入口為 tests/navigation/loop_erasure.gd，包含移除 vertex 的跨段去環、被移除格子的再次進入、資料重建、嚴格門檻、正負評分、去重與 256 名敵人的 Uniform／Softmax 配額，並檢查 32×32 合成房間網路的全部候選。

### 新增兵種

1. 在 `assets/data/troops/` 新增或複製 Troop `.tres`，設定唯一兵種 ID、名稱、模型、數值、評分權重與選路模式。
2. TroopCatalog 自動發現目錄及子目錄的資源，不需新增兵種腳本子類別或修改硬編清單。
3. 在波次編輯器選取新兵種並儲存；詳細欄位與刪除處理見 [兵種說明](../assets/data/troops/README.md)。
重用同一份 Resource，避免每隻小兵重新建表。每次新參數快照只對每格呼叫一次 evaluation；幾何與兵種候選計畫快取後，出生只取得已準備的路線。匯出 setter 會 emit_changed()；自訂會影響評分的欄位也應發出相同通知。地塊變更使原始分數與偏好探索失效，物理地圖變更再清除幾何代表池。

F1 的路徑來自本波每隻敵人的完整行程，不受評分正負值影響；預覽沿用實際分配，開波後維持固定行程。回歸入口為 `tests/enemies/troop_profiles.tscn`，Web 對照使用 `tools/web/verify_enemy_web.cjs --troops`。


## 關卡、ACT 與波次

F5 先完成啟動顯示預熱並進入開始選單，經選圖與本局設定後載入 `scenes/level.tscn`；關卡設定在 `assets/data/levels/frontier.tres`。Frontier 包含五個 ACT、每個三波，入口擴張改依全局波次，在第 5、10 波完成後觸發；第 15 波直接勝利。準備階段無時間限制，第一波及後續波次都由玩家點任一起點上方的「開始下一波」文字確認；下方橫排圖示表示該入口出發兵種，hover 才展開數量。沒有 60 秒倒數、自動開波或提早開始獎勵。每次確認後等待 1.5 秒才進攻。

介面場景是 `scenes/levels/level_hud.tscn`，包含頂部金幣、時間線、倍速與暫停，以及 `WorldActions/EarlyStart` 起點對話框；已實例化於 `level.tscn` 的 `LevelHUD`。時間線本身是 `scenes/levels/wave_timeline.tscn`，可直接在 2D 編輯器預覽。選取 WaveTimeline 後，可在 Inspector 的 Preview 調整波次索引、準備進度與戰鬥狀態，Appearance 可調字型、字級與顏色；執行時由關卡進度接管。時間線的節點數與 ACT 名稱來自 Level 資源。

- `LevelDefinition`：穩定 ID、前置關卡 ID、必含端點的地形 GridMap 場景、ACT 列表與 Phase 5 的 base_health／starting_gold／opening_shop／reward_final_act。標題／描述 key 由 ID 推導為 `ui.maps.title.<id>`／`ui.maps.description.<id>`，不保存額外名稱、翻譯 key、起終點座標、來源開關或 Marker Height。高度由 TerrainEndpoint.height_offset 控制，ACT 新入口及其預覽沿用第一個地形入口在 GridMap 局部座標中的高度偏移。準備時間、自動開始、開波額外獎勵與全局 ACT 擴張欄位已移除；各波完成獎勵仍由 WaveDefinition.reward 設定。新增 expansion_wave_interval：正整數覆蓋 ACT 旗標，按全局已完成波數觸發入口擴張，0 沿用各 ACT 的規則；最後一波一律不擴張。正式流程與時間軸共用 LevelDefinition.expands_after。
- 地形石柱（TerrainMountain 類別）：地形 GridMap 場景可放 `assets/models/environment/stone_pillar_tall.tscn`、`stone_pillar_grove.tscn` 或 `stone_pillar_ruin.tscn` 作為子節點，節點位於中心格、占該格 ±1 的 3×3。TerrainLayout 與端點一起讀取，石柱必須放在空格上，不可蓋住地塊、起終點或另一座石柱，否則回報設定錯誤。LevelSession 把它們複製進關卡，於 `_ready` 以 `TowerMap.add_obstacle()` 寫進 `occupied`（另記於 `obstacles`），因此行為等同一座預先蓋好的塔：防禦塔與地基不能疊上去（提示「被山擋住」），卡牌道路經過的格子會被 `card_ground` 裁掉，導航阻擋、兵營駐點與輔助設施檢查都直接沿用；它不是 DefenseTower，不進 `towers`，不能升級或移除，不參與遺物鄰塔、爆破手目標或單位檢視。入口擴張規劃把石柱格與輔助設施一起視為保留格。Frontier 使用 `scenes/maps/frontier.tscn`（繼承 `tile_map.tscn`）；2026-11-30 依使用者要求移除原本的高塔石柱 (9,-3) 與遺跡石柱 (16,3)，目前沒有正式關卡放石柱，兩座石柱的配置改存於測試副本 `tests/levels/fixtures/frontier_mountains.tscn` 供 terrain_mountains 回歸使用；`tile_map.tscn` 本身仍是 main.tscn／所有關卡共用的基底，不放石柱。選圖預覽取景會納入地形中可見模型在雲面以上的外框，避免石柱蓋到下方文字。
- 石柱也能從 GridMap 編輯器的調色盤直接畫：`mesh_library.tres` 的項目 14／15／16 是 stone_pillar_tall／grove／ruin（TileConstants.MOUNTAIN_SCENES，網格直接引用石柱 .res，由 build_stone_pillars.gd 一併寫入）。畫在石柱中心格即可，GridMap 的格子旋轉會沿用。TerrainLayout.extract_mountain_cells() 在讀取地形時（LevelSession 複製格子前、選圖預覽、關卡設定檢查）把這些格子換成石柱場景並清空該格，之後的 3×3 空格檢查、阻擋與入口避讓都與實例化子場景的擺法相同，遊戲地圖不會出現這些項目。
- `ActDefinition`：ACT 名稱、有順序的波次列表與 `add_start_after_completion`（預設 true）。完成這個 ACT 後若還有下一個 ACT，勾選才進入新增出生點流程；取消則直接進入不限時、手動開始的下一波準備。最後 ACT 直接完成關卡，即使選項勾選也不額外擴張。不同 ACT 各自保存設定。
- `WaveDefinition`：出生群組列表、共用移動速度與完成獎勵。
- `WaveSpawnGroup`：兵種、開始刻度、總數、每批隻數、批次間隔刻度與入口索引。
- `level_session.gd`：在遊戲節點 ready 前載入預設地形與端點，依序準備波次；管理防線生命、四次遺物、勝敗及清理。最後一波清完與在途攻擊結束後勝利；普通漏敵扣 1，boss 漏敵立即敗北，禁止因卸載或敗北取得波次獎勵。

可在 Inspector 開啟 frontier.tres 編輯，或另存一份關卡 Resource，指定到 level.tscn 根節點的 Level。地形使用可獨立編輯的 GridMap `.tscn`，不把地形資料混進敵人生成程式；範例引用 `scenes/maps/tile_map.tscn`。既有 main／9x9／11x11big 場景仍可獨立用於地圖與功能測試。

Godot 底部的「波次編輯器」可直接開啟關卡 `.tres`，分開選擇 ACT 及該 ACT 的波次。ACT 列提供新增／刪除 ACT 與「結束後新增出生點」checkbox，預設勾選；波次列提供新增／刪除波次，原有群組新增／複製／刪除及兵種、入口、開始時間、數量、每批隻數、批次間隔編輯保留。新增 ACT 附一個波次，新波次附一個使用預設兵種的獨立群組；新增 ACT 放在最後並選中，新波次插在目前波次之後。可以刪到沒有 ACT／波次，再透過新增按鈕重建，資料無效時禁止儲存；刪除 ACT 一併移除其波次，復原會完整恢復資料及原選取。

在同一波新增或複製群組，分別選兵種和「出生入口」。例如將士兵設為「固定入口 1」，大老鼠群設為「新增入口 1」，即可讓兩隊同時從不同位置出兵。固定入口依地圖原始起點編號，新增入口依玩家成功放置的順序編號。「最新入口」會隨玩家增設入口而改變。「入口 1＋自動分流」沿用原有權重，在入口 1 與玩家新增的入口之間分配整群敵人。

編輯器依本波之前的擴張安排列出新增入口。若玩家未能建成指定入口，該群組改從原始入口出兵，滑鼠停在選單上可查看備用入口。時間軸標明群組的入口設定，預覽依入口列出累計數量。預覽假設各次擴張皆成功，使用洗牌前的順序，實戰自動分流的出兵先後可能不同。

切分支後舊 dock 可能仍持有舊節點樹，新 tool 腳本先以安全查詢確認 ACT／波次控制項；缺失時跳過場景快取、讀取目前 wave_editor.tscn，只重建子介面並重新設定 unique owner／signal，保留根節點及其未儲存資料、選取與 Undo／Redo。刷新期間與離場通知有狀態守衛，不對不存在的 ActPicker 呼叫方法。實際編輯器回歸會重現舊 dock 並驗證恢復。

拖曳色塊可移動開始時間；預覽滑桿顯示指定時刻各兵種的累計出生數。按「儲存關卡」寫回原檔，或使用 Godot 儲存操作一起儲存；ACT／波次／checkbox、群組編輯與拖曳皆支援原生復原／重做及未儲存狀態追蹤。切換關卡可先儲存再切換。外掛已在專案設定啟用；若編輯器尚未重新載入設定，可在「專案 → 專案設定 → 外掛」啟用「波次編輯器」。介面場景位於 `addons/wave_editor/wave_editor.tscn`。

出生排程以開波為 0，所有時間保存為整數：`start_tick` 與 `interval_ticks`，每格固定 0.25 秒。例如開始 6 格 = 1.5 秒、間隔 2 格 = 0.5 秒。結束刻度由「開始 + (批次數 − 1) × 間隔」自動計算，間隔 0 表示同時出生。準備期與開波動畫獨立於出生排程。目前十五波均使用群組資料，間隔與群內刻度以 Resource 為準。

同波群組可重疊或留下空檔；即使當下無存活敵人，也要等未來群組全部出生並清場後才結束。同一兵種與入口跨群組共用整波的 `index / total` 路線配額，再只打亂各組內路線的出發順序。開波時固定路線、血量與速度，後續資料修改不會改寫待出生敵人。排程以絕對整數刻度判斷，慢幀會補上已到期的批次，不會把整段出生時間往後移。

`tests/levels/wave_spawn_groups.tscn` 驗證整數邊界、混合與重疊群組、空檔不提早結束、慢幀、快照、多入口及跨組配額。`Godot --editor -- --test-wave-editor` 在實際編輯器內驗證群組編輯、拖曳吸附、原生復原／重做，以及儲存後重載整數資料。

頂部時間軸固定 360px，在畫面中央顯示五個事件位置，配置為左一個過去事件、第二格為目前事件、右三個後續事件；開場左格留空；事件可為波次、遺物或新增入口，近結尾只顯示實際剩餘事件。波次全數保留為圓點，遺物雙菱形與入口門形加號是各自的事件（圖示本身就是獨立節點，不再附加波次圓點，下方顯示波次／遺物／新入口簡稱）；同波先遺物後入口。黑色實心點固定於第二格，事件整列向左滑，不再由左至右累積填色。波次的左滑使用既有開波前 1 秒二次 ease-in-out 進度，仍停留 0.5 秒才進攻；黑點同步以 sin 包絡最多放大 16% 再回復。第一波已位於目前格，只縮放而不滑移。遺物／入口事件使用 0.35 實際秒二次 ease-in-out 左滑及微縮放，不鎖事件操作，暫停凍結。準備期保留已完成事件位置，等待不滑動。ACT 名稱使用目前事件所屬 ACT，以 Medium 顯示於時間軸上方，跨 ACT 更新；垂直分隔線恢復於相鄰 ACT 之間，位於上一 ACT 的波次及其遺物／入口事件之後、下一 ACT 第一波之前，隨時間軸滑動且不佔事件格；保留五 ACT／十五波及原遺物節奏。兩側 HUD 向外布局，遺物數量變動不改變時間軸或黑點的螢幕位置。事件 tooltip 依滑動後實際座標命中。六個重用 marker（五格及裁切中的入場節點）和固定黑點避免逐幀重建節點。

頂部保持透明，倍速與暫停只顯示低彩度青灰色圖示；正常、懸停、按下與停用狀態都沒有按鈕背景，透過圖示顏色與透明度區分。樣式位於 `assets/themes/level_controls.tres`。點擊倍速圖示或按 Tab 依序切換 1x → 2x → 4x → 1x，以一、二、三個箭頭區分，只調整該關卡的戰鬥時鐘，包括出兵、移動、攻擊、投射物與狀態持續時間；開波過場、建築地塊、手牌、商店和鏡頭維持正常速度。Esc 或頂部暫停按鈕立即暫停 SceneTree 並將 Engine.time_scale 設為 0，同時鎖住選牌、旋轉、放置、商店與手動開波；遊戲中 Esc 優先於取消選牌／關閉商店，暫停保留原選取與商店狀態。快捷鍵按住不重複觸發，暫停時 Tab 只保留選單導覽，設定頁仍使用 Tab 移動焦點、Esc 返回暫停選單；1x／2x／4x 都不經過減速過渡。暫停時仍可滾輪縮放、左鍵平移與右鍵拖曳旋轉鏡頭，其他遊戲輸入由 HUD 攔截。暫停請求接受後立即停用頂部倍速與暫停按鈕，同時忽略其 hover／點擊；暫停期間也不接受程式發起的倍速切換。恢復後才重新啟用。右下選單使用右對齊的細字與透明底，不使用 hover／focus 底線，暫停／繼續時皆以實際 0.35 秒淡入／淡出，不受倍速或零 delta 影響；時長可在 `pause_menu_fade_seconds` 調整，淡出途中不攔截地圖點擊，連續切換會從當前透明度接續。樣式位於 `assets/themes/pause_controls.tres`；手牌與商店的呈現根節點在實際 0.35 秒內一起滑至畫面下方，時長由 LevelHUD 的 `pause_seconds` 調整，僅控制介面收合，保留選牌、商品及展開狀態；恢復時反向滑回。背景使用 `PauseBlocker/WhiteVeil` 的白色 ColorRect（透明度以場景中的 color.a 為準），隨右下選單一起淡入／淡出，圖示與選單保留原色。繼續遊戲或 Esc 會還原卡牌位置／選取及選定速度，未完成的開波過渡也會接續；介面收合途中恢復會立即繼續模擬，並從當前位置與透明度反向還原。「回到主畫面」會結束目前關卡，白色過渡遮住畫面前保持暫停，返回後可重新開始全新進度。選單節點位於 `scenes/levels/level_hud.tscn`，互動由 `scripts/levels/presentation/level_hud.gd` 管理；`tests/levels/level_hud.tscn` 與 `tests/levels/pause_navigation.tscn` 驗證 1x／2x／4x 下的立即暫停、暫停鏡頭、護盾投影像素、選單淡入淡出、遊戲與交易鎖定、快速切換與繼續；返回主畫面的完整往返由 menus/main_menu 回歸驗證。

暫停選單依序為「繼續遊戲／重新開始／進度／設定／回到主畫面」，支援英文。每列使用 `scenes/levels/components/pause_menu_item.tscn`，固定 Control 包住可動畫的 Button，hover 於實際 0.2 秒以二次 ease-in-out 左移 12px，文字變黑但不縮放；移開後反向還原。Button 的 Hover Shift／Hover Seconds 可在範本中調整。命中範圍包含原列與變形後的按鈕，HUD 也以相同範圍放行滑鼠；動畫不受 0 delta 或 1x／2x／4x 影響。鍵盤可切換六個選項，以文字顏色表示焦點。

重新開始先解除暫停並還原 1x，再以 SceneTree.reload_current_scene() 重載目前場景，回到第一波準備，重置敵人、商店金幣及初始手牌；關閉舊場景沿用清理保護。設定會開啟 `scenes/settings/settings_page.tscn`，隱藏暫停選單文字但保留背景遮罩與暫停狀態。返回或 Esc 只關閉設定並將焦點還給設定按鈕。`tests/levels/pause_menu.tscn` 使用實際滑鼠及渲染檢查 hover 進出、原邊緣命中、無橫線、雙語與設定，再由 4x 戰鬥中暫停並點擊重新開始，檢查重載後狀態。

開波提示位於 `scenes/levels/components/start_wave_callout.tscn`，上方置中的文字依語言顯示「開始下一波」／「Start next wave」，下方為橫排敵軍圖示；標題與橫排同置於先前設計的淡色對話框中，Shape/Background 與 Shape/Border 保留青灰邊框、切角和下方置中尖角；標題與圖示列均常駐，不加問號、倒數或獎勵。每個入口各有一份範本實例，隨相機平移／縮放更新投影位置，尺寸保持螢幕大小，hover 不縮放或上浮整組提示；部分超出視窗由視窗自然裁切，完全離開畫面才隱藏。開波時沿用 0.24 秒二次 ease-in 收回起點塔，下一波準備時以 0.36 秒二次 ease-out 回到原位，動畫隨暫停停止。LevelHUD Inspector 的 Start Retract Seconds／Start Reveal Seconds 可調整時長，Start Collapse Height 可調整塔內收回位置。商店開啟仍可點擊可見的開波標題。

Title 在整組提示頂部水平置中，下方 NextWaveIntel 依圖示框的實際寬度置中排列，hover 拓寬時同步調整整組寬度，保持出生點的投影錨點。對話框左右內距 12px、上下內距 8px、下方尖角高 8px，最小寬度 144px，隨內容自動延展；不使用原固定 216px 寬度或最多三列限制。單項範本 `troop_intel_item.tscn` 保存圖示、數量與邊框，平時不顯示兵種名稱，名稱以 tooltip 提供；點圖示沒有動作，不另外配置 ? 按鈕。

開波不發金幣；每隻有效擊殺發放 1 金幣，清完每波仍發放原 WaveDefinition.reward，遺物金幣也保留。已移除關卡的 Early Start Max Bonus、倒數比例計算與浮動獎勵文字場景；重複點擊不改變金額或重新計時。

### 擊殺金幣回饋

餘額變動與商品換牌分開更新。關店時只記錄最新餘額與刷新價，開店時套用到商品及刷新按鈕。開店中的單純收支即時更新價格顏色與可按狀態，保留當前卡面、排列與輸入焦點。

正式 LevelSession 於 EnemyWave.enemy_killed 呼叫 Shop.grant_gold(1, "enemy_kill", world_position)，沿用既有入帳／BalanceTrace／商店可購買狀態／HUD 更新；抵達、外部刪除及重複傷害不給擊殺金幣。Shop.gold_granted 在正數入帳後發通知，世界位置可省略；波次與遺物只回饋頂部數字。Popup 不計算或補發獎勵，略過動畫不影響入帳。

LevelHUD 的 CoinFeedback 預先實例化六個 coin_popup 範本，以單枚 16px 低飽和金色圓片 coin_popup.svg 呈現，沒有數字；繞中央垂直直徑翻轉，透過水平餘弦縮放及輕微明暗模擬正面／側緣／背面，0.6 秒內轉一圈。世界錨點保留死亡時視覺避讓偏移，使用 Camera3D.unproject_position 及反向 Canvas transform 投影；鏡頭移動時重投影，UI 尺寸固定，背後／畫外不新建動畫，畫內以 5px 邊界夾住。每個 Popup 0.6 實際秒，上浮 20px 後淡出；0.25 秒內、70px 內找最近既有錨點合併，累計內部金額並短縮放，不顯示數字、不重設生命。滿六個時仍先找候選，無符合者省略視覺。

ignore_time_scale Tween 在暫停時停止生命與縮放，仍隨可操作的鏡頭重投影；結算／離場清除。頂部金幣數字縮放至 1.055 再復原，0.25 秒限頻、不改容器排版。assets/audio/ui/gain_gold.mp3 是使用者原檔副本，native loop=false；走 Combat bus、增益 0.35、max_polyphony=1，至少間隔 0.25 秒且前次仍在播時略過，不疊音；暫停凍結、離場停止。驗證入口：`godot --path . --script res://tests/levels/coin_feedback.gd`。

水平線、波次圓點與 ACT 分隔線共用同一個由左至右的填色邊界，進度經過圖形時逐部分覆蓋，包含手動開波的 ease-in-out 動畫；填色終點對齊標記右緣，使該波開始時圓點或直線已完全填滿，戰鬥與下一段準備期之間不跳動。`wave_timeline.tscn` 的 Track／Progress 共用軌道與標記場景，Progress 以 Control 的 clip_contents 水平裁切，ACT Label 不受裁切。完整 UI 場景索引見 [scenes/UI_README.md](../scenes/UI_README.md)。

每波進入開場等待時立即取消選卡、旋轉狀態及卡片／地塊放置預覽，手牌滑到畫面下方，建造輸入暫停；點擊開波後立即執行，不等時間線動畫結束。等待期間商店會隱藏且不能重新開啟或交易。關閉商店不會解除等待／戰鬥鎖定；波次結束才恢復手牌與建造。商店仍於每波完成後發放該波獎勵。關卡使用各波指定配方，兵種與分配方式從 Resource 設定，不再顯示下拉選單。金幣顯示會同步獎勵、購買與重刷。

`tests/levels/level_flow.tscn` 驗證地形載入、ACT 切換、不限時準備與僅能手動開波、無開波獎勵、每波 1.5 秒開場等待（1 秒 ease-in-out＋0.5 秒停留）、慢幀與戰鬥停留、半寬置中佈局與餘額同步、手牌收回與 hovering 取消、不同波次獎勵、完成後禁止多開波次，以及多起點。

關卡清理與正常清場分開處理：關閉視窗時 HUD 可能先離開場景樹，之後最後一隻敵人的 `tree_exiting` 仍會觸發波次完成。LevelSession 在進入下一波前確認自身未排程刪除且 HUD 仍在場景樹；HUD 對離場後的準備期通知與投影呼叫直接返回，使用 viewport 前再次檢查有效性。`tests/levels/level_teardown.tscn` 覆蓋倍速、按鈕／內部開波入口、不同出生階段、場景移除與延後刪除，也保留正常完成及獎勵的正向驗證。

## 建置與驗證

Routing Sandbox 五塔移植的數值來源、精確範圍與索敵、迫擊砲固定落點的延遲傷害／單次爆炸、交叉火力全體攻擊、兵營駐點／接戰／反擊／重生、抽牌權重及資產重建，集中記錄在 [防禦塔資料](../assets/data/towers/README.md)。現版 Sentry 資源及候選不因移植回退。

C++ GDExtension 建置為 bin/road_graph.editguard.*，避免覆寫先前已載入的 DLL；Windows／Web 各自使用 debug／release 版本。SDK 與重新建置方式見 `native/README.md`。新擴充需重新啟動 Godot 後載入。

```powershell
./tools/build/build_native.ps1 -Platform windows -Target template_debug
godot --headless --path . --script tests/maps/tile_placement.gd
godot --headless --path . --script tests/navigation/portal_graph.gd
godot --headless --path . tests/cards/cards.tscn
godot --path . tests/cards/card_preview.tscn
```

`tests/native/portal_graph.cpp` 可獨立以 C++17 編譯；測試包含圖片配置、寬區入口、障礙兩側、外部支路、開口端點、2×2 換道、9×9 交會點迷宮、50×50 全滿，以及 3000 張隨機圖對照獨立障礙 flood-fill。

`tests/native/portal_routes.cpp` 以窮舉小圖核對所有最短路、距離、方向與計數，並測試多入口、障礙邊界、50×50、計數溢位與共用距離表。

`tests/native/diverse_routes.cpp` 對五節點圖的 25,600 組起終點以 simple-path 窮舉核對原圖最佳成本，驗證共用橋、反向繞行、非對稱成本、無重複節點、門檻與工作預算。`tests/navigation/route_planner.gd`、`tests/navigation/tile_costs.gd`、`tests/enemies/troop_profiles.tscn`、`tests/navigation/multiple_starts.tscn` 驗證實際地塊行程、局部同成本抽樣、設定失效、多起點與操作。

一次性尋路效能場景與歷史原始輸出已清除；`tests/navigation/navigation_optimization.gd` 與 `tests/native/tile_costs.cpp` 保留現行核心回歸。舊 ST／Yen／detour 演算法與失效測試也已移除。

## 更新模型

`assets/models/mesh_library.tres` 只供編輯器在地形 GridMap 上擺格子；遊戲、選圖預覽與主畫面都以 RoadSurface 產生的新路面顯示。2026-11-27 起舊道路 tile 來源場景、木橋來源場景、木頭材質與 build_tile_library.gd 已移除，模型庫成為固定資產，不再重建。

## Web 匯出

Web 音訊沿用預設 Sample。Godot 4.7.2 的 add_bus(-1) 會讓 JS Sample bus 順序與 AudioServer 不一致，可能把 Master→BGM→Combat 接成閉環而全部無聲（[上游問題 #119026](https://github.com/godotengine/godot/issues/119026)）。GameAudio 新增匯流排改用 bus_count = index+1，使 Master 直接連 destination，BGM／Combat 都送 Master；不以切換 Stream 或提高音量繞過。Chrome 首次有效點擊前 AudioContext 可能 suspended，點擊後自然 resume，無需修改瀏覽器設定。正式成品可使用 tools/web/verify_release_audio.cjs 量測瀏覽器 destination 的真實波形，驗證BGM、UI音效及靜音／恢復，不能只用 AudioStreamPlayer.playing 當作有聲證據。

正式 Web preset 排除 tests、addons、tools、native、reports、docs、build、製作來源與 Windows 二進位，以及舊獨立試驗場景／卡牌編輯 UI。仍採 all_resources，以保留 LevelCatalog 掃描、兵種路徑字串及卡牌 catalog 等動態載入；不可整個排除 scripts/tower_tile_editor，正式抽牌仍依賴 catalog／catalog_data。scenes/main.tscn 是正式 level.tscn 的共用基底，必須保留。

Windows 本機交付可將 tools/web/start_game.ps1 複製為輸出目錄的 StartGame.ps1，附 StartGame.cmd 呼叫它。啟動器使用系統 PowerShell 與 loopback TCP HTTP，不需 Python／Node；自動尋找 Chrome，提供 wasm MIME 與 COOP／COEP／CORP。必須完整解壓所有檔案後啟動，保持伺服器視窗開啟；不可直接雙擊 index.html 用 file:// 執行。上傳網站時只需輸出網頁及 wasm／pck 等遊戲檔，不需這兩個本機啟動檔。

維持 Compatibility／WebGL 2.0、單執行緒與 Extensions Support。需要對應 Godot 版本的 Web GDExtension export templates，以及 `bin/road_graph.*.wasm`：

```powershell
godot --headless --path . --export-release Web build/web/index.html
python tools/web/serve_web.py
```

開啟 http://127.0.0.1:8765/index.html。伺服器提供 COOP／COEP 標頭，正式部署也需對應的跨來源隔離設定。

Web 匯出引用 `assets/web/shell.html`，白底只顯示內嵌 Godot／團隊 logo，失敗才顯示訊息。引擎啟動 promise 與 ScreenTransition 首個 frame_post_draw 通知都完成後才移除 HTML 遮罩。版面、透明度及比例與 IntroLogos 一致，Web 先播放 0.8 秒 CSS 淡入，Boot 不重播。


## 設定頁面

哨塔射擊音效使用 `assets/audio/towers/sentry_shot.wav`：固定種子程序合成弓弦 pluck、短促 release 與箭矢氣流，0.22 秒／48 kHz／16-bit mono，峰值約 0.8 並有頭尾包絡。來源與重建見 `tools/assets/build_sentry_shot.gd`。`integrated/sentry.tscn` 明確指定 `ImportedTowerVisual.shot_sound`，`configure()` 保留此設定；實際 fire_event 沿用 AttackVisuals 的 Combat bus／-20 dB／六聲道及同類 25 ms 預算，預覽不出聲。`tests/combat/tower_integration.tscn` 驗證配置後音檔仍存在，實際渲染模式額外確認開火後播放池中有該音檔且走 Combat；headless 沿用原測試的 Dummy driver 靜音規則。

`settings_page.tscn` 使用全畫面透明 Control，process_mode 為 Always，直接加入 LevelHUD 的 CanvasLayer；與暫停選單共用主 viewport／canvas 及文字採樣，不經過 Window／SubViewport 的額外合成。頁面本身仍是可獨立重用的場景，不負責暫停、恢復或存取鏡頭，呼叫者決定開啟時機。

左側分類使用獨立 ScrollContainer，中央選項以 setting_row.tscn 排列左側 key 與右側 value，右側固定顯示原生垂直捲軸。全畫面根節點吸收內容外的滑鼠事件；中央 Panel 隨視窗尺寸調整至 90%，最大 1120×720，保持原有留白與整數座標置中。外觀由 assets/themes/settings.tres 與場景設定。

`configure(definitions, current_values)` 接受分類字典陣列及目前值；每分類有 label、options，每個選項有 key、label、kind（radio／checkbox／slider；舊 dropdown 也映射為文字 radio），選擇型另外提供 choices（label、value），可提供 default。slider 使用 0–100、步進 1 的 HSlider 與百分比文字，支援滑鼠及鍵盤。畫面保存獨立副本，發出 option_changed(key, value)，不存取關卡或修改引擎。radio 使用 ButtonGroup 保證互斥；切換分類保留值並回到清單頂部。open() 開啟，close() 關閉並發出 closed；主畫面與暫停選單使用同一介面。

`game_settings.gd` 是獨立引擎介接層，提供分類資料、讀取與套用設定：一般分類的語言文字 radio（繁中／英文）、顯示分類的 MSAA radio（關閉／2×／4×）、音效分類的全部靜音 checkbox 及整體／BGM／戰鬥音效滑桿。Master 控制全部，BGM／Combat 各自送至 Master；音量以線性百分比套用，0 完全無聲，靜音不改變原音量。LevelHUD 負責連接 signal、提供目標 viewport，並依 visibility_changed 協調宿主的背景輸入鎖定。設定立即生效，目前沒有磁碟持久化；不要描述為已完成設定存檔。新增功能只需擴充資料及介接層；新控制項種類才修改列元件。

`GameAudio` Autoload 在啟動時建立 BGM／Combat bus 與雙 BGM player，跨選單／選圖／關卡連續播放平時音樂。LevelSession 在 1.5 秒開波等待開始時要求播放號角並淡出平時 BGM，號角結束前 0.5 實際秒淡入戰鬥 BGM；wave_started 補接直接開波入口且不重播號角。波次等在途攻擊收尾後、勝敗、離場或失敗開波時淡回平時 BGM，不播結束號角。重複要求同狀態不重頭播放；快速返回仍在淡出的曲目直接反向淡化，取消開波也取消延遲接歌並以 0.25 秒淡掉號角。全部 BGM 播放基礎增益為 50%（與音量滑桿獨立相乘，平時、戰鬥與循環均適用），BGM bus 滑桿預設恢復為 50%，號角基礎增益為 50%（仍受 Combat／Master 控制）。一般淡化 1.5 秒，戰鬥結束／離場回平時改用 4 秒；包絡以 smoothstep 平滑起落，從當前增益接續。曲尾提前 2 秒以另一 player 從頭播放並交叉淡化，音檔原生 loop 關閉。所有包絡以單調實際時鐘更新，Always processing，不受遊戲倍速與暫停影響。號角與現有六聲道射擊池走 Combat，BGM 專走 BGM。BGM 使用使用者提供的 bgm_default.ogg／bgm_battle.ogg，來源副本位於 assets/audio/music/，原 MP3 副本已移除。OGG 的原生 loop 關閉，沿用雙 player 交叉淡化；正式執行不讀取原型專案。新 UI 點擊副本位於 assets/audio/ui/click.wav；GameAudio 監看新增 BaseButton 的 pressed，包含主選單、設定、暫停與卡牌，停用按鈕不會發出 pressed。點擊走 Master；按鈕 hover.mp3 與卡片 card_hover.mp3 副本同放 assets/audio/ui/，兩者增益皆為 0.25（click 為 1.0）、max_polyphony=1 並走 Master。一般 BaseButton 的 mouse_entered 僅對可處理、可見且啟用者發聲；CardButton 不接一般 hover，改由手牌／展開商店的穩定 hover index 變更觸發，避免動畫改變命中造成重播，游標停留同卡不重播。遺物卡以 audio_card_hover group 選用卡片聲。放塔／非法放塔副本位於 assets/audio/placement/，由 CardPlacement 權威提交結果觸發並走 Combat。非法地圖提交保留卡片與導航 revision，紅色預覽 shader 以實際時鐘短亮 0.4 秒，只改紅色格面及邊框，其他格色與攻擊範圍不變；移到新格、旋轉或轉為合法預覽即清除閃亮，不為動畫每幀重建網格。

勝利結算額外使用 assets/audio/music/victory.mp3（原檔副本約 3.918 秒、loop=false）。GameAudio 的獨立一次性播放器走 BGM bus、基礎增益 0.5；play_victory 取消號角接歌、把現有音樂在 0.3 秒內淡掉，勝利音效用 0.08 秒淡入，自然 finished 才以既有 1.5 秒包絡接回平時 BGM。play_default／begin_wave 會取消 pending，0.2 秒淡掉被中止的勝利聲；離場後不保留延遲接歌。RunStatus.finish 有同次結算守衛，避免重播聲音／彩帶。VictoryConfetti 為不攔截輸入的 2D Control，只繪左右各 12 個幾何碎片，局部 RNG 不消耗遊戲亂數；先向左右外側偏上噴發（尺寸不變、水平速度 100–210 px/s、阻尼 0.9），阻尼／重力／旋轉／淡出，最多 1.4 實際秒清空並停止 processing。四色為米金、柔金、藍灰、淡青；0.08／0.13 秒延遲，避開整個中央內容區及其 8px 邊距，失敗不啟動。不建立實體砲具、粒子煙霧或 3D 節點。

音訊回歸：`godot --headless --path . --script res://tests/menus/game_audio.gd`；移除 headless 可驗證實際音訊裝置、鍵盤滑桿及畫面（`.godot/audio-settings.png`）。涵蓋解碼／原生 loop 關閉、開波單次號角、循環重疊、取消延遲接歌、暫停／4x 實際時間、bus 路由、0 音量及三滑桿立即套用。主觀音量平衡與 Web 使用者手勢解鎖仍需真人試聽。

`tests/levels/pause_menu.tscn` 包含實際渲染／滑鼠操作，驗證分類、互斥、套用、翻譯更新、合成長清單、空白邊緣及清單上的點擊／拖曳／滾輪隔離、鍵盤啟用／焦點限制、返回／Esc 保持暫停，以及重新開啟與重開關卡。亦核對頁面與暫停選單的 viewport／canvas 相同，將設定文字與同位置、同字型／字級／顏色的主 HUD Label 逐像素比對。截圖放 `.godot/test-results/settings/`。
設定頁面以 StyleBoxEmpty 保持背景透明，不建立子視窗或離屏渲染目標。LevelHUD 使用原本 WhiteVeil，在 0.2 實際秒內增加到 Settings Veil Alpha（預設 0.82，至少保留原場景透明度），返回時恢復原值；不另加白色面板。設定開啟時隱藏起點開波對話框，避免背景按鈕干擾文字。

頁面內的分類、返回、radio 與 checkbox 共用 `scenes/settings/components/settings_button.tscn` 及 `scripts/settings/settings_button.gd`。透明 StyleBoxEmpty 保留命中尺寸，hover 僅將文字變黑，保留 Noto Sans TC Light 字重、原尺寸、布局及命中範圍，移開恢復原字色，不縮放。共用場景與暫停文字按鈕均啟用 oversampling_with_scale，讓字型採樣隨視覺縮放調整；NotoSansTC-Light.ttf.import 的 oversampling 維持 0.0，恢復依 viewport 自動取樣。固定 4.0 的全域改動在實際介面造成一般文字過細與破碎邊緣，已撤回；hover 不再縮放文字，不改動全域字型匯入倍率。視覺改善需比較實際畫面，不能僅以功能回歸通過判定。維持原本 Light 字重、字級、實際 scale 與命中範圍，沒有新增子 viewport 或位圖文字快照。一般按鈕焦點底線依實際時間以 smoothstep 由中心向兩側漸展，離焦反向收回，Focus Seconds 預設 0.2。分類、radio 與 checkbox 的底線只依 button_pressed 表示值；取消選中即收回，即使按鈕保留鍵盤焦點也不維持底線。radio 不使用圓點，checkbox 是純文字開關，不畫方框、勾或圖示，仍使用原生 Button 切換及 ButtonGroup 互斥。所有標籤與按鈕保存翻譯 key，由 Godot 原地更新翻譯；切換語言不重建列或分類、不搶回分類焦點，保留當前選項實例與底線動畫進度。白色遮罩與底線動畫皆不受暫停或倍速影響。右側捲軸採細線軌道與窄滑塊，hover 僅改色。主暫停選單維持既有動畫；上述樣式限定在設定頁面。
設定頁面顯示時攔截非 UI 鍵盤操作與未處理事件，Tab／Shift+Tab 在頁面可見、可用的控制項內循環，方向鍵也不能離開頁面；Esc 僅關閉設定並吞掉該次輸入。透明根 Control 用 GUI 事件攔截全畫面點擊，讓列元件、捲軸及 hover 仍可正常處理事件。

鏡頭的 `set_navigation_locked(bool)` 是通用宿主介面，與設定頁面沒有直接引用。LevelHUD 監看頁面可見性，在開啟時鎖定鏡頭並清掉已有角速度／按下手勢；鎖定也拒絕延後重播點擊。HUD 在設定顯示期間不執行原暫停輸入路由，讓頁面先處理 GUI。返回、程式解除暫停或 HUD 離場時解除鎖定；既有卡牌／交易鎖定與 SceneTree 暫停持續生效。`camera_orbit` 覆蓋設定返回後的正常鏡頭、卡牌及商店操作；`level_teardown` 覆蓋設定開啟時移除 HUD 的鎖定清理。
## 共用模型材質

道路、木橋、塔、端點非發光零件及正式三兵種共用 `assets/materials/solid_color.tres`。純色與原頂點色相乘後寫入 COLOR；CUSTOM1 保存原本粗糙度／反光，包含亮木板的差異。CUSTOM0 保存帶方向的四肢擺幅、起伏、側擺及關鍵影格間隔數 + 1；w=0 的靜態模型不執行步態。每幀相位與 blend 提交方式不變，不為材質整合新增節點、逐模型材質或移動時計算。來源 CPU 動畫仍保留，GPU Model 擺幅變更需重新烘焙。詳見 [材質格式與工具](../assets/materials/README.md)。

轉換工具直接處理目前保存的場景與 MeshLibrary，不重生原型或改路網；保留變換、動畫、項目編號及特殊材質。每格純色面合為一個 surface，柱底另列。雲、柱底漸變／生長、端點發光、透明戰鬥特效與 2D UI 不套用共用不透明材質。啟動仍明確繪製普通 MeshInstance 與敵人 MultiMesh，因為同一材質的不同繪製路徑可能有不同引擎 program。

### 材質組合與 shader 合併（2026-11-30）

場景與戰鬥特效共用 `SolidMaterials.opaque()` 或 `.transparent()` 的旗標組合，以顏色和數值區分外觀。施法瞄準指示另外需要穿透遮擋，下方說明它的預熱方式。

- 原本的「無光照不透明」發光件（塔燈火焰、信標、道路火把火焰、端點火焰、敵人夜間火把、爆破手引信火花）改用 transparent（alpha 1），外觀不變。
- 原本的加法混色光暈（塔燈、道路火把、端點、敵人火把、升級閃光）改為一般 alpha 混色、同樣的 alpha 值。暗背景下亮度接近，但不再疊加變亮，看起來像半透明的色盤。
- 命中碎片與爆破手的火球、衝擊環和火花使用一般深度測試，依 render_priority 排序。法術瞄準圈、中心點和目標標記共用專用的透明材質，透過 `no_depth_test` 讓玩家在城堡後方及道路外也能看清落點。開場使用同一個材質建立函式預熱。
- transparent 組合帶 vertex_color_use_as_albedo，疊在塔模型上的 overlay（升級閃光、放置失敗紅色）會乘上模型頂點色；albedo 超過 1 會被夾住，無法像加法那樣提亮，所以升級閃光改為暖白 (1, 0.9, 0.6)，紅色在暗部會較深。
- 兵營士兵血條原本用 billboard 旗標，後改為 `face_camera.gd` 每幀轉向相機；2026-12-01 起改由敵人狀態層（`enemy_status_overlay.gd`）以同一個 2D 批次繪製，與敵人血條同框線、同顏色、同透明度，滿血時同樣隱藏。士兵加入 `friendly_status` 群組並提供 `health_ratio()`／`bar_anchor()`，受傷時呼叫狀態層的 `wake()`；狀態層在沒有敵人但仍有受傷士兵時持續更新，兩者都沒有才停止。`face_camera.gd` 已刪除。
- 原本沒有任何旗標的一般材質（特殊地塊寶石／碎石、敵人火把木柄、Boss 落地碎石、道路火把燈柱）改用 opaque。F1 頂點標記與入口除錯覆蓋層改用 transparent。
- 沒有被引用的 `assets/materials/road.tres`、`stone_side.tres`、`stone_top.tres` 已刪除。

可合併的 shader 也一併合併，render_mode 相同才能共用 program：

- 遠方島嶼併入 `pillar_fade.gdshader`。新增 `haze`（>0 時依深度向雲色霧化）、`bob`（上下浮動）、`cloud_shadow_amount`（島嶼 0、不吃雲影）；`distant_island.tres` 把 cloud_height／cloud_top 壓到 -100／-99，所以不會溶進雲裡。島嶼因此也變成 cull_disabled。`distant_island.gdshader` 已刪除，Boot 預熱不再另外畫島嶼（石柱已涵蓋同一 program）。

點光源預熱：OmniLight（迫擊砲落地光、夜間火把與塔燈）會讓 solid_color 改用另一組 program（少了 DISABLE_LIGHT_OMNI），一般網格與 instancing 各一個。Boot 的 `_warm_world()` 在遠離 GridMap 的位置放一盞不投影、範圍 1.2 的 OmniLight，照亮一般網格、方塊與敵群格式的 MultiMesh；GridMap 道路與之後的敵人預熱必須不被照到，才會編出無光版本，所以光源在預熱結束時立即 `free()`。開場正交相機固定寬度（`keep_aspect` 寬度、size 14.2），窄畫布（例如 F12 停靠）不會把預熱場景左右兩端裁掉。Web 實測：第一波不再編譯新 program，最長一幀由 4.3 秒降到 14 ms。
- 主選單雲層併入 `cloud_layer.gdshader`。新增 `horizon_start`／`horizon_end`（0 為關閉；選單用 55／155，遠處漸成單一天色並去掉星星）、`star_density`（選單 0.45）、`star_threshold`（選單 0.8）、`star_rays`（選單 0，不畫十字光芒）。星星的大小範圍與雲隙門檻改用關卡值，選單星星略有不同。`menu_cloud_layer.gdshader` 已刪除。

修改前後的截圖在 `.godot/test-results/rendering/material_merge/`（before／after／compare）。截圖用的暫存場景是本機的 `tests/_tmp/material_shots.gd`；全專案材質稽核是 `tests/_tmp/material_audit.gd`，正式資源中唯一不合規的是沒有任何資料引用的 `assets/models/enemies/slice_a/*_gpu.res` 指向的原始 GLB。

### 時段光源與雲色（早上／中午／黃昏／夜晚）

LevelDefinition 的 Presentation 群組有 `time_of_day`，可引用 `assets/data/rendering/time_of_day/` 的 morning／noon／dusk／night（TimeOfDayPreset）。整局固定、立即套用，沒有漸變；空白維持 `main.tscn` 的 Sun 原設定，dawn.tres（清晨，原本的中午）與原設定相同。noon.tres 是晴天：雲隙天藍，並以 `sun_glow`（shader global，`assets/shaders/cloud_sun.gdshaderinc`）在雲海與選單雲層的右上角畫出太陽圓盤、暖色光暈與緩慢旋轉的光芒；只是全域參數，不增加材質變體。LevelSession 在 `_enter_tree` 載入地形後呼叫 `TimeOfDayPreset.claim()`，一次套用三組設定：

- **方向光**：關卡 `Sun` 的顏色、強度與 rotation_degrees（X 為仰角，越負越高；Y 為方位）。陰影開關、透明度、模糊與模式保持場景設定，不增加 shader 變體，光源 key 不變。色塊式明暗依實際光向量量化，換方向會讓明暗分界跟著移動。
- **環境**：複製一份 Environment 後改背景色、環境光顏色與強度，不改寫 Boot 共用的 `level_environment.tres`。DisplayWarmup 的 context key 改用 `environment_key()`，忽略這三個只影響 uniform 的欄位，所以換時段的關卡沿用 Boot 預熱，不重複準備。
- **雲色**：Art Slice G 的 project shader globals `cloud_low`（雲隙／稀薄處）與 `cloud_high`（雲頂），由 `cloud_field.gdshaderinc` 的 `cloud_color()` 讀取，因此雲海三層、柱底漸變與遠方島嶼的霧化同時變色；全域參數只是 uniform 值，不新增材質組合或 WebGL program。

雲色是全程序共用的全域值：關卡 `_exit_tree` 以 `release()` 還原成 Project Settings 的預設值，主選單與選圖預覽因此維持原外觀。換場景時新關卡可能先加入、舊關卡才移除，所以只有最後 claim 的關卡能還原。`tools/assets/review/sky_moods` 會直接改寫同一組全域值，只供美術比較。

| 時段 | 光色 | 強度 | rotation_degrees | 環境光（強度） | cloud_low → cloud_high |
| --- | --- | --- | --- | --- | --- |
| morning | (1, 0.86, 0.72) 杏色 | 0.55 | (-40, 60, 0) 偏低、東側 | (0.68, 0.7, 0.82)（0.25） | (0.74, 0.76, 0.88) 淡藍 → (1, 0.9, 0.8) 杏色 |
| dawn | (1, 0.941, 0.847) 原設定 | 0.6 | (-55, -25, 0) | 原設定（0.23） | 原預設 (0.79, 0.84, 0.88) → (0.995, 0.997, 1) |
| noon | (1, 0.96, 0.88) | 0.6 | (-60, -30, 0) | (0.6, 0.72, 0.86)（0.23） | 天藍 (0.54, 0.75, 0.94) → 純白；`sun_glow` 1 |
| dusk | (1, 0.55, 0.32) 橙紅 | 0.5 | (-40, -120, 0) 偏低、西側 | (0.78, 0.52, 0.42)（0.28） | (0.86, 0.46, 0.34) → (1, 0.78, 0.56) 橙紅 |
| night | (0.6, 0.7, 1) 冷藍月光 | 0.25 | (-45, 150, 0) | (0.32, 0.4, 0.62)（0.4） | (0.16, 0.2, 0.32) → (0.38, 0.44, 0.6) 深藍 |

背景色在 noon 為原 (0.9, 0.925, 0.94)，其餘接近各自的雲色。dusk 依使用者要求以橙紅為主，不帶紫色；morning 依使用者要求為杏色帶一點藍：雲頂杏色、雲隙淡藍。dawn 的雲色、背景與環境光須等於 project 預設與 `level_environment.tres`（回歸檢查）。頂列 HUD 是透明的，不加任何底色或漸層。夜晚雲色太暗時，預設的 `hud_light_text`（目前只有 night 為 true）讓 LevelSession 在建立 HUD 後呼叫 `HudTextPalette.apply_light()`（`scripts/levels/presentation/hud_text_palette.gd`），只對既有控制項加顏色覆寫：時間軸以 `WaveTimeline.set_palette()` 改 ACT 名稱／波次標籤／軌道為淡色，目前波次為淡色實心點、其他波次改深色填心成為空心環；金幣數字、防線數字、倍速／暫停圖示、Boss 標籤、遺物疊加數量（RelicChoice.count_color）與新敵人通知文字都改成淡色。`integrity.svg` 本身以 #527b7d 描邊，Button 的圖示顏色是相乘，所以防線圖示使用大於 1 的倍率換算回同一淡色。暫停選單、手牌、商店、對話框與結算都有自己的底板，維持原配色。

色塊式明暗以 NdotL>0.6 為全亮，平地 NdotL＝sin(仰角)，所以仰角低於約 37° 時地面只到中階、整體偏暗；dusk 原為 -18° 偏暗，依使用者要求提高到 -40°；morning 也同樣由 -25° 提高到 -40°。正式關卡指定為：tutorial 清晨、frontier 早上、highroad 中午（第三關）、bridge 黃昏（第四關，前置加上 highroad）、lantern_pass 夜晚。主選單封面循環改用 dawn → dusk → night → morning，維持原本封面外觀。bridge（黃昏雲橋）已修好地形：Start2 所在格改為道路、城堡兩側改為直路。ActDefinition 可另設 `time_of_day`，前一個 ACT 清完時以 `TimeOfDayPreset.blend_to()` 用 4 秒漸變到新時段（雲色、星空、太陽光暈一起過渡），之後重新 claim；bridge 為 ACT 1–2 黃昏、ACT 3 `twilight`（暮色）、ACT 4–5 夜晚。回歸：`godot --path . --script res://tests/levels/time_of_day.gd`（實際渲染；`--headless` 只驗資料），驗證四份預設的光源／環境／雲色、陰影設定與共用 Environment 不變、預熱 key 不變、離場還原雲色、新舊關卡交疊時不誤還原、中午等於原設定與未設定時的畫面，頂列沒有底色、只有 hud_light_text 的時段改用淡色文字與圖示、其他時段維持原深色字，以及四時段兩兩畫面不同；截圖在 `.godot/test-results/levels/time_of_day/`。

### 色塊式明暗（Cel shading）

世界物件的直接光以 `assets/shaders/cel_light.gdshaderinc` 的共用 `light()` 量化為三階平塊，而不是平滑漸層；solid_color（道路、木橋、塔、端點、敵人，含 enemy_walk 相容入口）、柱底與遠方島嶼共用的 pillar_fade 都 include 同一份（2026-11-30 起島嶼不再有獨立 shader）。表面朝向 `NdotL` 大於 CEL_LIT（0.6）為全亮、大於 CEL_MID（0.2）為中階（CEL_MID_LEVEL 0.5）、其餘為暗階；邊界以 CEL_EDGE（±0.015）做窄 smoothstep 反鋸齒。方向光投影陰影另以 ATTENUATION（已含 shadow_opacity，正式 Sun 陰影內約 0.38）低於 CEL_SHADOW（0.7）判定為硬邊陰影，只能把該面壓到中階、不會再壓到暗階。不可改回把 `NdotL × ATTENUATION` 一起門檻化：陰影貼圖的自我遮擋（shadow acne）會讓側面在門檻上下翻階，畫出鋸齒狀磚紋。正式 Sun 下頂面為全亮，受光側面與落在陰影中的頂面為中階，背光面為暗階。環境光、emission（柱底雲色、島嶼霧化）與 Art Slice G 雲影（乘在 ALBEDO）不量化，因此雲影仍是柔和漂移；高光改為硬邊亮點，只在 ROUGHNESS<1 的面出現，柱底／島嶼／粗糙石面沒有高光。寫了 `light()` 後 render_mode 的 diffuse_burley／specular_schlick_ggx 不再生效。

### 路面外觀

`scripts/map/tile/appearance/road_surface.gd` 的路面是單一平整淺石英灰（`ROAD` d6d7d3），不再鋪石板；不可通行的灰化路面為 `INACTIVE` a3a8a7。只寫頂點色到共用 solid_color 材質，沒有貼圖、額外 shader 或高光：正交鏡頭下整片平面的視線方向相同，加高光會讓整條路同時亮或暗。路肩斜面配合色塊光照改成硬邊：每個網格 quad 以中心點取一個平色，不再逐頂點漸層。原本烘焙在路面上、靠近路肩的接觸暗帶（CONTACT_SHADOW_*）已依使用者要求移除，路面整片同色，邊界只靠斜面自己的色塊明暗；`tests/road_refinement/bank_contact.gd` 改為驗證兩個相反視角下路肩旁路面與路中央亮度一致（比值差 <3%），取樣高度使用 `ROAD_HEIGHT`。路面高度 `ROAD_HEIGHT` 為 0.025（原本 0，使路面不再顯得陷太深；數值等於敵人／塔的 GROUND_OFFSET，腳與塔基剛好貼地），路肩頂 `BANK_HEIGHT` 仍為 0.065，斜面寬 `BANK_SLOPE` 0.028。塔／石地的地基格 `GROUND_HEIGHT` 與路面同高，否則路面接到塔地基處會出現露空的縫；島緣草皮唇邊的下斜量相對地基高度計算，平地唇邊保持水平，避免島嶼凹角露出小三角縫。

路面上鋪一層低矮地磚（`_pavers`）：`paver_layouts()` 以固定種子 `PAVER_SEED` 產生 `PAVER_VARIANTS`（16）種版型，每次執行都相同。每格先隨機選方向切成兩條 0.5 寬的長條，每條是整塊 0.5×1、對半兩塊 0.5×0.5，或錯縫 0.25＋0.5＋0.25；0.5×0.5 再以 35% 機率切成兩塊 0.25×0.5（方向隨機）。第二條的接縫一定避開第一條，所以不會出現四塊磚交會的「十」字縫。`paver_layout()` 依地圖座標挑版型，並避開左方與上方鄰格的版型。超出路面的部分被路肩裁掉；一塊磚跨越路面的多個矩形時，各部分共用同一頂面而無縫相接。地磚是斜邊梯台：底邊從半格線退 `PAVER_FOOT`（0.025），頂面退 `PAVER_TOP`（0.05），所以 0.5 格的磚是底 0.45、頂 0.4，相鄰兩磚頂面間距 0.1；只有磚塊自己的外框做斜邊，被路肩或路面矩形切開的邊保持垂直。高度 `PAVER_HEIGHT` 0.015，每塊亮度在路面色 ±`PAVER_SHADE`（3%）內變化；磚縫露出的路面底色比路面色暗 `FLOOR_DARKEN`（2%），木橋接頭的路面也用同一底色。版型索引會加入 MeshLibrary 快取鍵，最多多出 16 倍路面網格變體。敵人貼地高度 `EnemyConstants.GROUND_OFFSET` 因此改為 0.04（路面 0.025＋地磚 0.015），兵營友軍的站位 `barracks_system.world()` 也加上同一偏移；塔的 `TowerConstants.GROUND_OFFSET` 仍為 0.025（塔建在地基格上）。

木橋橋頭（`item()` 的 wood 分支）在橋格內補一段閉合楔形：先從路面底 `ROAD_HEIGHT` 以地磚斜邊的比例（`PAVER_FOOT` 內爬到 `PAVER_HEIGHT`）升到地磚頂，再幾乎水平接到橋面 `BRIDGE_DECK_HEIGHT`（0.051）；兩側與背面的側壁向下延伸 `BRIDGE_HEAD_DEPTH`（0.06），避免從路肩轉角旁看到天空。島緣唇邊落在路面上的那段（例如路面通往橋的盡頭）改用路面底色，不再畫成一條草皮。

### Art Slice G 塔模型的牆面與牆頂

六塔幾何由 `tools/assets/blender/art_slice_g/towers.py`／`style.py` 以純 Python 產生，Blender 與遊戲共用同一份資料。`wall_ring`／`wall_rect` 先建一圈連續牆殼（`<prefix>Shell`，grout 色，每邊在角落以斜接面和鄰邊密合，門洞處切開），石磚只是淺浮雕：與牆面方正對齊、不再隨機旋轉／位移，背面埋入牆殼 0.012、正面凸出 0.012，磚面位置等於舊版平均磚面，所以苔蘚、門框、射孔的半徑不必調整。迫擊砲與十字火力的八角牆頂改為 `ring_prism` 產生的單一斜接八角環（外上緣倒角），不再是八條直方塊在角落互相穿插。為了讓其他零件不變，牆磚仍消耗與舊版相同的亂數。

重建流程：改 `towers.py`／`style.py` 後執行 `python tools/assets/blender/art_slice_g/gltf_writer.py <暫存目錄>` 產生 GLB（遊戲用的 GLB 由這個寫入器產生，未改動的塔會逐位元組相同），複製到 `assets/models/towers/art_slice_g/`，再以 Godot 4.7.2 `--headless --import` 及 `--headless --script res://tools/assets/build_art_slice_g.gd` 重建 `integrated/<塔>_part_*.res`。建置工具每次都會重編 `*_art.tscn` 的 unique_id，若結構沒變就還原那些 tscn，只保留真正改變的網格。可編輯 `.blend` 與預覽由 `"D:/Blender Foundation/Blender 5.2/blender.exe" --background --factory-startup --python tools/assets/blender/art_slice_g/build_blender.py` 產生（blend／previews 不進版控）；不要用它的 `--export` 覆蓋遊戲 GLB，Blender 匯出器輸出的節點順序與舊檔不同。

弩砲弓弦（`BowString±1`）掛在各自的 `StringAim±1` 父節點下：`StringAim` 放在弓臂尖端並朝向 nock，承接動畫的位置／旋轉軌道；`BowString` 的靜止旋轉為單位矩陣，只播沿弦方向的縮放軌道。不要把旋轉和不等比縮放的軌道放回同一個節點：節點靜止姿勢帶旋轉時，動畫混合器會把縮放套到錯的軸，弦長固定為 1、超出 nock，造成兩條弦交叉。

調整階數或門檻只改 include 的常數，三個 shader 同步生效；include 是同一 shader 內容的一部分，不新增材質組合、Resource 或 WebGL program（AGENTS.md 的兩組 StandardMaterial3D 限制不受影響）。透明特效、UI、雲層與 SolidMaterials 的 StandardMaterial3D 未量化。回歸 `tests/enemies/solid_material.gd` 的像素比對改以 `tests/enemies/cel_reference.gdshader`（同一 include＋uniform 顏色）為參考，並另畫一顆平滑球體驗證 ≥90% 像素落在三個主要亮度階；測試期間把 cloud_shadow_strength 設 0 以隔離雲影。修改前後畫面在 `.godot/test-results/rendering/cel_shading/`。

## 開始選單

施工狀態提示放在本局設定左側「額外事件／啟用」右側同一行，使用不參與容器排版的 Label；右側起始手牌保留原 ui.run.prototype_hint 提示，輕鬆／標準／挑戰僅切換單句 ui.run.construction.* 文案，不改實際戰局。橋梁（bridge）在地圖說明下方、操作列上方的既有留白顯示未完成訊息，額外節點不參與原 VBox 排版。橋梁仍遵守原解鎖條件；解鎖後點「下一步」不進設定頁，只讓「未完成」三字以 0.665 實際秒變紅、左右搖晃及復原，連點重播，切圖／語言還原。中英文 prefix／word／suffix 分開保存於共同翻譯表，以便只動畫三字。

F5 先載入 `scenes/menus/boot.tscn`，完成共用顯示準備後以白色轉場進入 `scenes/menus/main_menu.tscn`。啟動場景明確保存相機、方向光、原敵人 renderer 與載入介面，與關卡引用同一份 `assets/data/rendering/level_environment.tres`；沒有關卡、敵群、導航或商店。主選單參考原型的左側徽記／標題／操作與右側折線雲橋構圖，使用目前專案內素材與 Compatibility 渲染。Home 的 VBox、Label、開始／設定／離開按鈕、SettingsVeil 與共用 SettingsPage 均明確保存於場景，文字仍使用翻譯 key，透過主 CanvasLayer 繪製；按鈕沿用設定頁的 Light 字重、僅變黑、不縮放的 hover 與底線互動，開始／設定／離開使用相同的青灰色一般狀態、黑色 hover 與深青色焦點，不為開始按鈕單獨覆寫金色。

`scenes/menus/components/menu_stage.tscn` 是純顯示場景，明確保存起終點、Camera3D、光源、Environment、三張雲層 PlaneMesh，以及 Bridge/Tiles 這個 58 格 GridMap（2026-11-27 起改用遊戲同款新路面：網格庫 `assets/models/menu/menu_bridge_library.res` 是 RoadSurface 依原本 58 格道路／柱子／木橋配置一次產生的顯示項目，全部畫成可通行路面，GridMap 位移 (-0.5,0,-0.5) 對齊原本整數座標的舊實例）。沒有路網建圖或遊戲控制器，不依賴原型專案路徑；改橋形要重新以 RoadSurface 產生網格庫。Bridge 的 0.8 秒浮起與 Home 的 0.6 秒淡入由場景 AnimationPlayer 保存。相機無遊戲鏡頭輸入腳本。底層雲與關卡共用 `assets/shaders/cloud_layer.gdshader`（2026-11-30 起，原 menu_cloud_layer 已合併），以 horizon_start／horizon_end 讓透視遠景漸淡成單一天色、星星格子放大；其他兩層雲採低透明度，沒有體積霧或 Forward+ 依賴。

選圖預覽（scripts/menus/map_preview.gd）讀入地形後，以 RoadSurface 依地形格子與端點（基地＋入口決定灰色死路）產生同款新路面的 SurfaceTiles GridMap，並把地形自己的 mesh_library 設為 null 隱藏編輯器格子；端點與石柱仍是地形子節點照常顯示。

`scripts/menus/main_menu.gd` 只連接明確節點的意圖與場景切換，沒有在執行時建立 UI／地形。開始遊戲開啟選圖頁，在原頁按「下一步」把描述區替換為本局設定，確認「開始作戰」後一次性交接選中 Level Resource，透過共用 level.tscn 執行；有重複點擊保護，回到 1x、未暫停的第一波準備。沒有存檔時不顯示繼續遊戲。正式關卡仍可直接以場景執行。

開始選單實例化共用設定頁，透過同一個 GameSettings 介接層讀取／套用目前 viewport 設定。開啟設定時隱藏 Home，以實際 0.2 秒加強白色遮罩；設定頁攔截全畫面滑鼠與鍵盤焦點。返回／Esc 還原選單並將焦點交給設定按鈕，選單背景雲層持續顯示。語言、MSAA 與 AudioServer 靜音於本次執行跨關卡切換保留，沒有新增磁碟保存。桌面離開會關閉遊戲，Web 隱藏離開項目。

`tests/menus/main_menu.gd` 以 SceneTree 測試實際選單、三種視窗尺寸、顯示橋景與按鈕取景、共用設定、雙語、開始遊戲的真實場景切換及進入後的暫停設定。截圖寫入 `.godot/test-results/menus/`。Web 測試匯出工具依目前 main_scene 欄位替換測試入口，不綁定舊關卡入口。
### 地圖選擇

`scenes/menus/map_selection.tscn` 明確保存標題、徽記、地圖名稱、切換箭頭、索引、描述、關卡規模、固定本局選項與返回／下一步／開始作戰按鈕，使用主 CanvasLayer，不建立子 viewport。風格沿用透明背景、淡青文字、Light 字重、僅變黑、不縮放的 hover、底線與 0.35 秒淡入。返回／下一步／開始作戰均沿用共用按鈕的一般青灰色、黑色 hover 與深青色焦點，不設定金色的一般狀態覆寫；失焦及底線收回時回到一般青灰色。中間留給正交地形預覽；頁面沒有卡片填色或額外彈窗。單張地圖的左右箭頭使用透明停用樣式，只有多張時才啟用循環切換。

選圖資料自動掃描 `assets/data/levels/` 及子目錄的 LevelDefinition，使用 ResourceLoader.list_directory 相容匯出後的 remap。Level 自己保存穩定 ID 與 Required To Complete Levels，標題／描述 key 由 ID 推導；不需單獨的選單 Resource 或遊戲場景。目錄產生 MenuMapDefinition 作為暫時顯示資料，ACT／波次數直接由 Level 計算，獨立測試場景不列入。`scripts/menus/map_selection.gd` 只更新固定控制項、選擇索引及流程步驟，發出 map_changed／launch_requested(definition, run_options)／back_requested；主選單協調預覽顯示、相機與真正關卡切換。

`scenes/menus/components/map_preview.tscn` 是單一延遲載入的預覽宿主與正交相機。選中時直接實例化該 Level 的 terrain，保留道路與端點。切換先釋放舊地形，不同時建立所有地圖。副本在進樹前移除腳本並停用處理與碰撞；不初始化關卡、交易、路線規劃或波次。格子範圍在換地圖時量一次，視窗改變只重算相機尺寸。Top Clearance／Bottom Clearance／Horizontal Fraction 可在 Inspector 調整相機為 UI 保留的取景空間，Zoom 以自動取景為基準縮放顯示。相機俯角維持 45°，X 較長時水平旋轉為 0°、Z 較長時為 -90°，使主要長軸水平；場景明確設定 Zoom 為 1.0、Bottom Clearance 為 280px，預覽比原 1.25 倍縮小 20%；Footer 寬 900px、上緣距畫面底部 265px，地圖名稱／資訊區較前版上移 60px，底部操作仍靠近原畫面下緣，不改動正式地形。

選圖時隱藏主選單的裝飾折線橋，切到正交相機與真實初始地形；在選圖步驟按返回或 Esc 還原原透視橋景及開始遊戲焦點。本局設定中的返回或 Esc 先回選圖並保留暫定值；選圖再返回才還原主畫面。完成兩步並按開始作戰後，以選定選項的關卡場景載入，保留語言、MSAA、靜音及第一波手動準備規則。新增選項與前置 ID 的設定見 [關卡說明](../assets/data/levels/README.md)。

LevelCatalog 建立 ID 字典及去重鄰接清單，以 Kahn O(V+E) 檢查前置關係並逐層產生拓撲列表：先列出無前置的根，每層按 ID 字典序排序，整層完成才進入下一層。所有前置先於後代，同層不受父節點、目錄掃描或通關狀態影響；含排序的完整建立成本為 O(V log V + E)。重複 ID、缺失前置、環與錯誤分支的後代鎖定，錯誤項目留在正常 DAG 後按 ID／資源路徑排列，其他分支正常。解鎖為全部直接前置已通關，通關事件以字典刷新狀態，不在每幀走圖。未解鎖可預覽，顯示缺少的前置名稱，下一步／開始與宿主啟動均攔截；草稿顯示資料尚未完成。空目錄顯示沒有關卡。

LevelProgress 只在最後一波完成時保存穩定 Level Id 到 user://level_completion.cfg，跨次啟動保留；Web 為網站的持久檔案系統。只保存通關集合，不保存進行中局面；壞檔讀取不覆寫既有記憶體集合。LevelLaunch 只作一次性資料交接，在 LevelSession 進樹前套用，沒有改寫預設 PackedScene／Resource；重開關卡重新交接目前 Level，失敗及返回主選單清理待交接。

`tests/menus/main_menu.gd` 也驗證開始遊戲不直接進關卡、三種尺寸的地形取景與操作、唯讀地形一致性、單地圖箭頭停用、雙語資訊、返回／Esc 相機恢復與選定 Level 的真正切換。選圖截圖位於 `.godot/test-results/menus/map_selection_*.png`。

### 本局設定

本局設定與選圖共用同一個 MapSelection、地形預覽與主畫布。頁面用 MAP／OPTIONS 兩個步驟，在 Footer/Column/Details 的固定 104px 高區域內切換 Info 與 RunOptions；前者保存索引、描述及 ACT／波次數，後者使用水平排列的兩個 CenterContainer，各自包住一個 VBoxContainer，形成兩欄、兩排，左上難度、右上起始手牌、左下額外事件、右下暫定提示，欄間距 64px、排間距 24px，兩欄各 418px；選項文字 18px，提示 12px。置中的是每欄完整的 VBox 內容，內部 HBox 與提示文字均左對齊；_align_option_keys() 在就緒與翻譯更新時依該欄最寬的標籤設定共用 Key 寬度，對齊選項起點。Key 的 OptionLabelPadding 保留左側 12px 透明內距。Details/Divider 在中央以 1px 淡青 ColorRect 分隔兩欄，只於選項步驟顯示且不攔截滑鼠。Heading 的標題與三段流程標示保持原樣。各單選列在頁面就緒時綁到同一個實例內 ButtonGroup，避免共用按鈕範本各自複製群組後失去互斥。操作沿用透明文字、hover 僅變黑、不縮放與選中底線；不另外生成設定頁、對話框或視窗。

第一步按下一步只展開本局設定，不載入關卡或使用全畫面過渡；返回／Esc 在設定步驟只回選圖，保留原控制項、地圖與值。_set_step() 保留仍可見控制項的焦點，滑鼠點返回時讓返回底線持續展開，原開始按鈕正常收回；僅在焦點不存在或原選項已隱藏時才把焦點交給下一步，避免一次點擊造成焦點往返與底線反轉。切換時不調整 Footer 位置、相機、地圖倍率或頁面標題；地圖名稱與箭頭保留原位置，設定步驟只停用換圖操作。底部 Actions 使用場景中固定位置／尺寸的按鈕，只把下一步文字改成開始作戰，避免文字變長後推動返回按鈕。CompactOption 是共用 Theme 的 Button variation，使用 18px 字級、32px 最小高度及原本色彩／hover；選項底線的 Underline Inset 為 1px，其他共用按鈕仍為 5px。get_run_options() 每次回傳獨立字典，包含 difficulty、starting_hand、extra_events，最後按開始作戰才隨 launch_requested 發出。這些選項目前僅為可操作原型，頁面明示尚不影響戰局；主選單接受啟動意圖但不把暫定值套用到 Level、商店、波次或 GameSettings。新主畫面實例恢復標準／隨機／關閉事件的預設值。

實際渲染回歸另比較切換前後固定節點的位置與尺寸、相機 transform／size／v_offset、描述區內容不溢出，並驗證同場景與 viewport、三種尺寸、單選互斥與文字開關、雙語切換、逐步返回並保留值、最後一次性啟動意圖與新局預設；截圖為 `.godot/test-results/menus/run_setup_*.png`。

### 白色畫面過渡

選圖最後按「開始作戰」時使用 `ScreenTransition.change_scene(path, &"prepare_for_play")`。完整白畫面呈現後先顯示「載入戰場」，等待 UI 繪製才同步載入目標；此階段沒有可靠百分比，因此隱藏進度條。一般主畫面／選圖切換及返回主畫面維持原本過渡。

可選準備契約讓轉場層暫存並停用新場景的 processing，呼叫指定方法並接受 `report(completed, total, translation_key)`；轉場層不讀取 Level、EnemyWave 或 PortalMap。使用方法名稱而非來源節點回呼，避免選單釋放後失效。完成後還原 processing，再淡出白畫面與載入介面；準備失敗或目標離場時回到來源場景。輸入鎖定持續到淡出結束。

LevelSession 依序準備入口圖、第一波獨立兵種／入口的候選池、尚未準備的顯示代表；這階段的總工作數已知，完成一項才推進一格。Frontier 第一波依目前 Resource 準備各兵種／入口組合（恢復的本地編成目前只有 Quickfeet／入口 0）；工作數依候選池與尚未預熱的代表動態計算，顯示代表包含 Phase 5 Boss。耗時不相等，因此條形不是時間估算。候選池只查詢 plan，不分配配額或打亂出發順序。準備期間拒絕開波，完成後仍為手動第一波準備。

`enemies/rendering/display_warmup.gd` 是保留 Resource 與完成紀錄的 Autoload。`enemy_render_signatures.gd` 依有效材質的儲存設定、shader code、紋理身分、每個 surface 的頂點格式及 primitive、一般／MultiMesh、蒙皮／blend shape、陰影與 overlay 計算組合；排除網格形狀、模型名稱、變換動畫及 Resource 名稱。含腳本或非變換動畫軌的場景保守區分。原三種 GPU 模型共用 shader 與頂點格式，僅 Soldier 作為繪製代表；各自步態參數不產生新的 shader source。新六種兵帶有獨立模型腳本，保守地各自預熱。啟動場景另以塔底座的純顯示網格實際繪製普通 MeshInstance 路徑，與敵人 MultiMesh 共用材質；因引擎可能依繪製方式分出 program，仍保留兩種繪製代表，不初始化塔或戰鬥。外部場景材質仍保守區分，不宣稱已枚舉引擎所有 shader 版本。

2026-11-30 補齊：簽章把只改節點 transform 的腳本（`TRANSFORM_ONLY_SCRIPTS`，目前 Art Slice G 的 `miniature_enemy.gd`）視為可合併，九種 Art G 敵人共用一個代表，開場敵人預熱只剩 soldier 與 ravager 兩輪。`boot.gd` 的 `_warm_world()` 另畫只在關卡出現的世界材質：GridMap 道路與柱子道路（solid_color／pillar_fade 的 instancing 版本）、石柱、遠方島嶼，以及雲層、道路流量、放置格面與教學 hologram 材質的面片；畫兩幀後釋放節點、資源由 DisplayWarmup 保留。`boot.tscn` 的 Sun 陰影設定與 `main.tscn` 相同，避免開場編到沒有陰影的 shader 版本。

Web 量測（2026-11-30，AMD 內顯／ANGLE，探針包住 WebGL linkProgram）：從開場到教學關，整個遊戲約需 105～110 個 WebGL program；預熱只決定它們在開場還是進關卡時編譯，不會減少總數。要縮短總等待時間只能減少 shader 種類，每多一支 shader 通常多 5～14 個 program（一般／instancing／陰影／深度等版本）。Art G 敵人因此改用 solid_color（調色烘進頂點色、CUSTOM1 寫粗糙度 0.9 與無高光），不再有獨立的 enemy_muted shader。預熱時島嶼與效果面片不投影，與遊戲設定一致，避免多編陰影版本。

完成紀錄以主 viewport、MSAA、Environment 設定、可見光源種類與陰影配置分組；改設定、新材質或不同配置會重新準備。代表 Resource 保留到執行結束，避免換場景釋放材質；不跨次啟動保存 GPU 編譯結果。獨立 `enemy_render_warmup.gd` 將代表放在目前相機前，使用原 renderer 推進模型／步態與頭頂狀態並等待實際 draw，再移除；目標 renderer 中途離場則取消，未完成項目不記入快取。代表不進入正式敵群，不操作行程、戰鬥或 RNG；不重建 256 個敵人，也不增加正常移動的工作。Headless 只完成工作計數；直接 F6 執行關卡不經選單準備契約。新特效或執行期更換材質未保證涵蓋；單個同步動作仍可能令載入 UI 暫停，沒有假動畫進度。

載入外觀明確保存在 `scenes/interface/components/loading_display.tscn`，由啟動及轉場共用，為置中標題、階段文字、2px 細線 ProgressBar 與完成數，支援英／繁中。`tests/menus/startup_loading.gd` 驗證啟動代表去重、透明材質不誤合併、資源保留、關卡重用及 MSAA 改變補漏；`tests/menus/scene_loading.gd` 驗證直接開選單的補漏路徑、未知／已知進度、代表繪製、RNG／波次隔離、正常開波、清理及失敗／取消恢復；失敗案例會產生預期轉場錯誤訊息。

Boot 使用相同全白 IntroLogos，加上 LoadingDisplay.compact 的細進度條與小字；桌面播放 0.8 秒 logo 淡入。預熱完成後以 ScreenTransition intro 模式交接，主選單首次繪製後先淡出 logo 再淡出白底。未知工作量不顯示進度條；一般選圖／關卡轉場仍沿用白底載入訊息，不顯示開場 logo。

主畫面與地圖選擇雙向切換、確認本局設定並進入遊戲，以及暫停選單「回到主畫面」，共用 `scenes/interface/screen_transition.tscn`。它是持續跨場景存在的 ScreenTransition Autoload，明確保存頂層 CanvasLayer 與全畫面白色 ColorRect；根節點 Duration 預設 0.5 秒。`scripts/interface/screen_transition.gd` 的 `run(action)` 在白畫面下執行呈現切換，`change_scene(path)` 切換真正場景，透過 started／covered／finished(error) signal 提供生命週期；呼叫者決定目的地及遊戲狀態，過渡層不引用選單、關卡或鏡頭。

前半段 0.25 實際秒以二次 ease-in-out 變白，等待完整白畫面完成繪製後才執行切換，接著以 0.25 秒淡出；場景載入時間額外保持白色。Tween 忽略 Engine.time_scale 並在 SceneTree 暫停時繼續。過渡接受後立即攔截輸入，拒絕重複切換；Autoload 維持在 root 的最後一個子節點，使其先於場景的 GUI 前置輸入處理器阻擋滑鼠、鍵盤與鏡頭操作。新場景加入後重新維持順序，淡出完成才解除遮罩與輸入鎖定。主選單與暫停宿主不再用 Button.disabled 表示離場鎖定，保留文字、焦點底線及 hover 動畫的正常呈現；重複呼叫仍由 _starting／_returning_home 與 ScreenTransition.active 防護。暫停 Theme 另明確指定透明的 disabled StyleBoxEmpty，避免未指定時回退到 Godot 預設灰色底框。

從暫停返回時，LevelHUD 立即標記離場狀態並透過通用 navigation lock 清掉已有鏡頭手勢；舊關卡保持暫停及零模擬速度，直到白畫面下移除。主畫面就緒時恢復未暫停與 1x；再次開始建立新關卡、初始金幣、手牌及第一波手動準備，語言、MSAA 與靜音沿用本次執行設定。切換失敗也會淡出遮罩，由宿主恢復可操作選單。

`tests/menus/main_menu.gd` 驗證完整往返、每次 covered 的白色像素、過渡期間 Esc／重複操作隔離、4x 戰鬥暫停返回、舊關卡釋放與再次開始的全新進度。白畫面截圖與結果寫入 `.godot/test-results/menus/`。


### 寬路流線的顯示投影

WideRoadFlow從雙向接口找最大矩形道路臂與共享交會區，將原RoadFlowPhases保存的完整已分配行程投影到各臂中心，窄入口共用真實接口過渡；L／T共用交會點，不逐候選換道畫出額外短支線。原行程時間逐步保留，投影成同點的換道作停留，反向端點／時鐘及原始流量來源均獨立。每格仍只畫一次，shader取透明度max聯集；寬路的片段數可變，不截斷原資料。建築預覽只多交接既有proposal.snapshot，不改WaveSpawnSchedule。凹槽／橋頭／十案例及像素驗證見 [道路修正](road_visual_and_placement_refinement.md)。

### 手動調整流量中心線外觀

在 Godot FileSystem 開啟 `scenes/navigation/road_flow_renderer.tscn`，選根節點 RoadFlow，Inspector 展開 **Flow Appearance**：

| 欄位 | 預設 | 用途 |
| --- | --- | --- |
| Highlight Color | RGBA (0.953, 0.914, 0.804, 0.96) | 局部亮段顏色；RGB 改色，A 控制亮段對比與強度。 |
| Highlight Length | 0.50 | 亮段長度（格）；越大亮段越長，間隔依最長完整行程步數配置，不會每兩格重複。 |
| Line Width | 0.055 | 高流量線寬，單位為格；增大更粗，低流量自動較細。 |
| Flow Speed | 0.28 | 筆觸滑行速率；0 停止筆觸，值越大越快。 |

儲存場景後重新 F5／F6 即套用。這些 export 值會在每個 renderer 就緒時寫入其獨立 ShaderMaterial，請優先在根節點調整，不要只改 Material 的同名參數，否則開始遊戲時會被 export 值覆寫。Shader 原始碼位於 `assets/shaders/road_flow.gdshader`；phase_offset 供像素測試使用，不需手調。中心線的樣式改變不影響配額或實際敵人行程。

米白筆觸不保留任何固定底線。只有有限長度的柔和細線沿道路前進，前後端以 smoothstep 完整漸淡至透明；不使用 glow／emission。渲染器從已分配的完整行程保留每次到達相位，不修改路線、配額或 RNG；全體／篩選重用同一 shader TIME，但分別使用各自完整行程的相位表及週期，間隔依最長完整行程設定，避免每兩格重複一個亮段。Highlight Color／Highlight Length 控制筆觸外觀，Line Width／Flow Speed 的場景覆寫仍優先。

Highlight Length 的 Inspector 滑桿範圍為 0.10～20.0，Flow Speed 為 0～10.0；兩者皆允許直接輸入更大的數值。增加長度時，筆觸週期至少為長度的兩倍，保留前後透明區間，避免長筆觸重疊成永久底線。這些範圍不會重設場景既有數值。

## 效能量測的分段與對照

### 顯示預熱與實驗分支

舊版由 EnemyWave 自動執行的兵種顯示預熱、LoadingOverlay 場景、processing 鎖定及 presentation_ready／presentation_prepared 已移除，避免與已 PR 的 `feat/outer_game_ui` 啟動預熱及地圖轉場載入重複。目前統一由 DisplayWarmup、Boot 與 ScreenTransition 負責顯示準備；本分支維持路線建池、配額與移動資料優化。

正式 F5 入口經 Boot 與主選單；直接 F6 執行關卡或 mixed_256 試驗場才略過選單預熱。開波維持道路計畫、start_allowed、戰鬥／ACT 階段及 1.5 秒正式開場等待等原有檢查。移除的是顯示載入流程，不是 C++ 候選池或其快取；不能把歷史預熱報告當成目前的首次出兵表現。

LevelSession 的準備期 signal 同時包含載入鎖定，所有入口按鈕、情報及中心線在 prepare_for_play 期間一起停用並於完成後恢復；共用設定頁也隱藏全部入口，不只第一個。StartWaveCallout 的 NextWaveIntel 實例明確保存 anchors 布局模式及標題下方 32px 起點，布局由宿主場景提供，不依賴被實例化場景根節點的偏移，避免 Web 匯出後清單回到零偏移、覆蓋標題。

`tests/enemies/mixed_256.tscn` 保留報告相同負載供手動重現，啟動時建立合成地圖、16 塔與三兵種測試副本，完成建池後等使用者按開始，不含自動量測。清場重開使用正常敵人離場路徑，等待刪除完成並清除飛行攻擊／效果，再以相同 EnemyWave 與候選快取建立下一批；不重新建立地圖或偷偷重載 renderer。「重新載入場景」則重建整個場景，Web 頁面冷啟動仍須重新整理瀏覽器。操作入口見 [測試說明](../tests/README.md)。

P99 判因採固定 simulation delta／相同暖機與取樣步數，核對完整路線、末端戰況及逐幀工作計數；wall 幀間隔仍直接量測。以 process_priority 前後的 Time.get_ticks_usec 探針分開節點更新、戰鬥、模型／避讓、狀態及 pre/post draw，viewport CPU／GPU 計時另列。Performance.TIME_PROCESS／TIME_PHYSICS_PROCESS 是定期更新統計，不代替逐幀分段值。固定工作量校準、硬體計數及同版本互比可辨識環境吞吐量變化；保留全部有效慢樣本，不把校準後或挑選較快輪次當作遊戲修正收益。調查證據與範圍見 [P99 判因報告](../reports/p99_investigation_2026-10-22.md)。

## 第一關與沉浸式引導（2026-11-30）

第一關「雲海警報」沿用 `tutorial` 存檔 ID、晨光及折線地形，改為兩幕六波。開場無塔，首波由正式的射擊與兩名臨時護衛應戰。首波後發一次劇情補給：補足至兩張指定塔的正式價格＋一次刷新費＋10 金幣，另發哨塔、迫擊砲、弩砲、兵營四張施工卡。兩種引導模式共用波次、補給與正式交易規則。

`TutorialCardRecipe` 只保存塔種與地塊配方，`make_card()` 經 BuildCard.from_parts 讀 TowerDefinition.card_price。原 3／13／14 等教學專價與 Starting Cards、Guided Cells 已移除。現在是買哨塔→新建→撤回→轉向重放→用補給哨塔牌疊升（可撤回並分開部署）→刷新一次→買交叉火力→新建→另外三張補給→第二波後基地升級。玩家在合法區域自由選位置；必要建造階段要求新建，避免把有限卡牌用於疊塔而無法達到五座實體塔。

`TutorialDirector` 負責狀態與動作政策，`tutorial_steps.gd` 列出一般對話轉移與焦點角色，`TutorialDialogue` 負責閱讀與按鈕，`TowerDemonstration` 負責獨立示範生命周期。相同政策接到 CardPlacement 的選牌、點放、拖放、轉向、法術與升級，Shop 的開店／購買／刷新，BuildHistory 撤回及 EnemyWave 真正開波入口。RelicChoice、SpawnExpansion 與 SpecialEventManager 在首次介紹期間亦驗證政策。UI 同步停用手牌與商品；暫停／設定／離場及相機仍可使用。過期對話按鈕由 revision 拒絕，同幀重複動作不跳步。

採購以成功訊號及實際持牌確認，刷新只有在刷新步驟才推進。新商品與重複通知都不會讓已購入的牌退回購買。建造、撤回與升級依真實成功訊號推進；升級沿用首次 5／10／15 塔快照。第一次新法術介紹取實際持牌與所選升級的頻率說明；未使用的牌保持原數值。

首次瞄準把 EnemyWave 與 Combat 的 process_mode 暫存後設 DISABLED，手牌、相機與 UI 繼續；命中後或離場恢復。第一次空射會顯示重試文字、保留牌，取消亦不消耗。其他施法仍沿正式道路外合法規則，援軍／固守保留原對象限制。護衛透過 BarracksSystem.summon 建立，波次收尾由原臨時士兵清理規則移除。

六塔示範從正式商店 catalog 取得 TowerDefinition，在同世界另建無 LevelSession、商店與手牌的局部導航／戰鬥樹，使用正式模型、射程 UnitRange 與攻擊策略。練習敵人只停住行走，保留真實生命、標籤與傷害；至少實際造成傷害才開放繼續。轉向／重播先關閉舊示範；返回、完成與離場中止出兵、清空投射物、移除整棵樹並還原鏡頭。展示不連接金幣、圖鑑、關卡進度、塔數或撤回系統。

對話保留單側細線與淡色漸層，依視窗調整比例和換行。焦點沿用卡面四角與世界模型投影，等手牌／商店進場後才定位。副官與首次事件介紹使用 layer 21、焦點 20，確保位於事件牌上；暫停／結算時隱藏。遺物與事件正式操作時收起副官說明，讓出選項空間。

第 3 波依正式順序領遺物、由玩家提交新入口，等道路完成後提醒用收入補強新方向。第 5 波從第一關專用的補給／寶石事件池選事件，第 6 波走普通勝利、解鎖與直接下一關。普通關卡保留原九事件池及原規則。重玩每次可選完整或略過，準備期可重看六塔。通關、重玩與主選單共用普通 RunStatus 按鈕，舊教學專用結算分支已移除。

流程表、波次、經濟與驗證結論見 [第一關設計](tutorial_campaign.md)；F6 入口 `scenes/levels/first_campaign.tscn`，人工步驟與有界命令見 [教學測試](../tests/tutorial/README.md)。本次 headless 結果只驗證資料、輸入、邏輯及布局，不包含 GPU 畫面與聽感。

## 塔牌疊加與遺物（Phase 3）

遺物三槽依序為通用、場上塔種弱關聯專屬、任意專屬；後兩槽不以通用補位，專屬不足就減少選項。熟客優惠每局只能取得一次，取得後成功付費刷新 3 次，下一次免費，免費使用後重新累積；計次跨波次保留，由 CardShop 保存。重算塔效果不清除計次，移除遺物或建立新局才重置；失敗、暫停、規則拒絕、候選池空白及一般開店發牌不計次。reroll_price 保留基礎費用，current_reroll_price() 提供本次實付價格給扣款與介面，免費時零金幣仍可刷新；交易與動畫守衛防止連點或 signal 重入重複消耗。

完整資料、每級倍率、21 件塔／通用遺物參數、三槽抽取、協同、巡航射程聯集與迫擊砲新時序見 [Phase 3 系統](phase3.md)，驗證入口見 [tests/relics](../tests/relics/README.md)。ACT 完成先等待既有投射物；第 3／6／9／12 波後選遺物，最後 ACT 直接結算；準備與交易鎖定覆蓋整個過渡。舊的迫擊砲開火即傷害規則已被取代。

### 基地遺物

shockbase／rebuild／focus_beam 的 RelicDefinition.base_relic 為 true、tower 為 null：抽取時落在三選一第一格（通用槽），卡面使用自己的 accent_color，圖示是白色遮罩並以 ui_icon_mask 上色，使用情境顯示「基地」。執行邏輯集中在 `scripts/relics/base_relics.gd`（BaseRelics），由 LevelSession 建立並加在 UnitInspection 之後，左鍵點擊基地時先於單位檢視處理。

- shockbase（`max_health_penalty`=5、`damage`=20、`radius`=4）：LevelSession.max_base_health() 回傳 base_health − 5×份數（至少 1；base_health≤0 的舊測試關卡不受影響）。取得時把目前防線夾到新上限。每次漏敵在 LevelSession 判定敗北前呼叫 on_enemy_leaked：在基地播放迫擊砲落地衝擊波，對以格為單位水平距離 ≤ radius 的其他存活敵人造成傷害，不含漏進來的那名。
- rebuild（`heal`=2）：_finish_wave_transition 開頭（波次結束且未敗北）回復防線，不超過上限。
- focus_beam（`damage`=10、`ticks`=60、`duration`=1）：場上有存活敵人、未暫停、未結算、未用過時，基地上方顯示 Label3D「點擊基地：集中光束」，滑鼠射線打在基地平面上 0.85 格內即發射。以遊戲時間每 duration/ticks 秒結算一 tick，慢幀以迴圈補足；每 tick 對目前目標造成傷害。光束是基地到終點的一條線：目標失效時改選離基地最近的敵人，終點從上一個位置（beam_end）沿直線在 SLEW_TICKS=6 個 tick（0.1 秒）內滑到新目標，滑動的 tick 照常從 60 tick 中扣除但不造成傷害；第一次鎖定直接貼上目標。光束沿用 combat.visuals.add_beam，不新增材質。RunRelics.spend() 記錄已用（RunRelics.spent），遺物仍持有但失效，遺物列圖示 modulate.a=0.35；移除最後一份時一併清除。發射期間基地水晶發光：BaseRelics 找出 goal 模型中使用同一個 emission 青色材質的三個零件（稜柱與上下圓錐），複製該材質作 material_override，依 glow（0～1）把 albedo／emission 插值到白色、emission 能量 0.25→1.2；白色 albedo 加白色 emission 讓受光與陰影面都飽和成白，所以「不受陰影影響」不需要 unshaded 旗標或新 shader。0.08 秒亮起、結束後 0.3 秒淡回，glow 歸零即移除 override。

回歸 tests/relics/base_relics.gd（含卡面、提示、光束與遺物列截圖）。

## 敵軍協同與專用路線（Phase 4）

六種新兵種仍由 TroopCatalog 自動發現。Tile Cost Reduce 區分 Add／Max／Min，硬性資格先於 Uniform／Softmax 與 TrafficWeights；飛行高度、群體大小、減傷、嘲諷、治療與癱瘓參數均在 Troop Inspector。普通 Cost 的有限池和 strict threshold 不變。拒馬目前只作用於 small＋ground；窄口只作用於 large＋ground；flying 不套地面設施倍率。

WaveSpawnSchedule 先分配整群入口／路線，再展開獨立個體，固定所有行程、生命、速度與能力快照。群內短間隔、最後不足額群、跨 SpawnGroup 共用配額及不洗牌預覽共用此入口。一般兵種的批次與刻度語意保留；鼠群每群的開始間隔至少容納群內的 0.25 秒間隔。

PortalMap 的 route_history 記錄地塊接入路線的波次，與預覽／普通候選快取分開。原生 RoadReducedRoutes 處理 Tile Cost Reduce 的 Max／Min 模式。

EnemyAbilities 在敵人移動後、友軍／塔攻擊前共用空間索引結算治療、前搖與癱瘓。盾衛優先只套用到合法單體目標，全體範圍攻擊照常。來源死亡、離場、清波及重開清理所有癱瘓，重疊不累加；在途攻擊快照照常結算。

情報列的兵種圖示點擊沒有動作；圖鑑未知種類首次實際出生才顯示通知按鈕；點擊消除當批通知，開獨立旋轉模型＋文字視窗，不開進度頁。通知與遺物詳情共用 HUD 暫停擁有權，真實 hover 入口見 tests/synergy/input.tscn。獨立可玩場景與驗證命令見 [驗收說明](../tests/synergy/README.md)。

## UI Slice A

固定五事件時間線、遺物圖示列、實際出生通知、三欄進度頁及 v1 保存相容性已取代舊常駐情報與雙排商店規格；現行責任與驗證見 [UI Slice A](ui_slice_a.md)。

頂列追修：防線盾牌與數值、金幣、遺物、時間線、未讀通知與操作按鈕同高。時間線固定五事件，保留 ACT 名稱與遺物雙菱形；各指定項目支援hover資訊，詳見 [UI Slice A](ui_slice_a.md)。

### 調整個別音檔的基礎音量

在 scripts/audio/game_audio.gd 的音量常數區調整：CLICK_GAIN=0.55 作為基準；EFFECT_GAINS 的 click 另乘 0.2，實際為 0.11，hover、card_hover 各乘 0.25，實際為 0.1375。字典另包含、placement、wrong_placement、gain_gold。VICTORY_GAIN=0.8 控制勝利，BUGLE_GAIN 控制號角，BGM_GAIN 控制全部背景曲的基礎增益。0.0 為靜音、1.0 為音檔原音量，修改後重新執行。遊戲內「設定 → 音效」的整體／BGM／戰鬥滑桿是額外 bus 倍率：勝利隨 BGM，金幣／號角／放置隨戰鬥，點擊／hover 直接隨整體。改單一音檔請調上述基礎增益；滑桿預設是另一個層次，DEFAULT_BGM_VOLUME 不等於 BGM_GAIN。


### 2026-11-08 結算整合

防線與 Boss 留在 layer 5，結算獨立 ResultLayer 為 layer 8。保留 Sandbox 勝利音效、碎紙與輕量結算；新增 main 返回主選單與普通關卡下一關操作。所有正式關卡勝利直接載入下一張已解鎖地圖，第一關完成後直接進入 Frontier；重複結算不重播，轉場失敗可重試。


## 特殊事件 V1

正式關卡每五個完成波次、排除最終波，依序在 ACT 遺物與入口擴張之後進入必選的九事件二選一；時間軸以特殊事件圖示佔獨立事件格。所有選項先驗證資源／塔目標／新路可行性，處理期間禁止一般建造、交易與開波，並由單一提交守衛防止連點重入。選塔完成後才恢復準備。

事件效果使用本局狀態及可編輯 Resource。特殊牌共用原庫存與放置，永久地塊以 special_occupied 併入導航障礙；塔的數值刷新同時套用本局事件傷害倍率，藥劑只有該次忽略上限。增援追加於下一波的 WaveDefinition 深複本，fixed_start 群組逐入口生效，情報與實際出兵共用同一排程。小寶石獎勵加到正常波次 reward，碎石的當波傷害減成在開波時鎖定。獨立新路以建造用成本搜尋後經原 ConstructionLayout／Snapshot 提交，未改 CandidateRoutes／RouteDistribution。

九事件、資料欄位、道路搜尋條件、重複事件效果及所有自行決定的預設值見 [special_events.md](special_events.md)；可指定事件的試驗場與 Windows／Web 回歸入口見 [驗收說明](../tests/events/README.md)。

## UI/UX 與入口自由放置（2026-11-19修正）

第二關禁止基地東側半平面入口，由 LevelDefinition.expansion_blocked_goal_sides=2 保存，候選及提交都檢查。生成道路保留初始路形但允許玩家後續施工接路：ConstructionLayout 的可選 join_generated 流程只開啟實際施工處的雙向出口，普通塔牌／道路卡／地塊共用；未施工平行路與手動封口不受影響。完整規則見下方現行說明。

入口擴張沿用 Level／ACT 的時機，不再顯示方向選擇按鈕，直接提供全部允許區域的候選格，由玩家 Hover 預覽並點擊放置；只排除上一次成功擴張的區域，沒有替代才回退。共用幾何搜尋只追加合法道路、優先近基地才合流；不修改敵人導航。完整參數、護盾／死亡快照、驚嘆號 Hover、逐筆未讀 Badge 與可收合遺物列見 [現行說明](ui_ux_expansion.md)，此規則取代舊方位按鈕及系統自動落點／常駐兵種圖示／死亡即關閉面板的描述。

## 底部部署模組與基地商店入口（2026-11-29 更新）

手牌預設使用 deployment_background.svg／deployment_frame.svg 的米白細線與輕角飾，保留低飽和塔種分類及主要圖示；選中才加強外框，SHOP presentation 仍用原素材。三條傷害／攻速／描述書籤沿用原資料、右側展開與商店最右牌向左展開的規則，只柔化紙色和陰影。

ShopView/Entry 已移除；商店只由點擊基地開啟，HUD 不再預留補給箱空位。商店外側傾角為 1.5°，右側留白 8px、底部布局由 24px 減至 8px（沿用 2.5px 垂直微調），手牌弧度不變。四張商品依序由基地局部 `(0,1.4,0)` 的投影發出，刷新牌最後；每張由 18% 大小展開至原扇排，飛行 0.38 秒、錯開 0.045 秒，原布局與購買／刷新規則保留。開啟只讀世界錨點、不移動基地；重新開店不重新抽商品。中途收合、重新開啟或改視窗尺寸會取消舊 Tween 並收斂到目前狀態。教學焦點改追蹤基地模型投影，購買步驟仍使用原卡面焦點。基地拾取用既有 UnitPick 的模型AABB與transform，UnitInspection在沒有單位命中時轉給Shop.try_open_from_world；無檢視器的工具場景由CardPlacement補接。持牌、拖牌、單位命中、暫停、開波／戰鬥、入口／事件／遺物鎖及轉場優先，全部入口沿用Shop.can_open與原交易規則。沒有新增世界碰撞或基地常駐浮標。
