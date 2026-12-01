# 第一關：雲海警報

第一關沿用 `tutorial` 存檔 ID，共兩幕六波，防線生命 20。通關後解鎖 Frontier。對話使用文字按鈕，滑鼠移上時顯示底線。空白鍵可繼續閱讀；是否參加教學及是否觀看六塔介紹由玩家自行選擇。

打退第一批老鼠後，副官說明法術補充與保留，再詢問是否觀看六塔展示。展示使用正式塔牌數值，教學與圖鑑共用內容。第二座敵營開放後僅派出士兵；其他兵種仍從原入口進場。首次遺物與特殊事件都先呈現簡報，按繼續後才開啟選項。

Godot 開啟 `scenes/levels/first_campaign.tscn`，按 **F6** 即可開始完整試玩。這是正式 LevelSession 的入口，會保存通關進度；自動測試才使用隔離存檔。F5 仍可由選關的「第一關：雲海警報」進入。每次進關與重玩都可選完整引導或略過引導。

## 原卡關原因與資料修正

舊 `TutorialDirector.setup()` 將每次 `shop.rerolled` 都連到 `Stage.BUY_NEW`。買下交叉火力後，`_on_purchased()` 解除購買及刷新規則、進入 PRACTICE，卻留下這條連線。因此玩家尚未放牌就刷新，會重新進入購買步驟；舊流程也沒有根據已持有的牌恢復狀態。原 `assets/data/tutorial/intro.tres` 的交叉火力另有固定 `price = 13`，三張起始牌保存 3／14／11 等歷史價格，與現行正式售價分離。

目前只有 `reroll` 步驟接受刷新並推進。必要商品購入後記住實際卡牌；`buy_first`／`buy_second` 也會檢查手牌，已持牌直接進放置步驟。商店出現另一張同種商品不會改變任務。`TutorialCardRecipe` 只保存 Tower 與 TilePreset，經 `BuildCard.from_parts()` 取得官方價格，沒有價格欄位。實際交易、扣款、放置與發牌仍由原系統負責。

## 流程表

正式中英文全文集中在 `assets/translations/card_names.csv` 的 `campaign.*`，以下列出每段劇情、玩家操作與狀態恢復規則。對話標題與長文分開；一般介紹按繼續，操作步驟等待成功事件。

| 步驟／進入條件 | 副官的目的與玩家學習 | 聚光燈／允許操作 | 完成條件、恢復與離開清理 |
| --- | --- | --- | --- |
| mode：正式入場 | 選完整引導或略過；同一套戰鬥與補給 | 模式按鈕，保留上方暫停／設定 | 選完只前進一次；重玩重新選，沒有跨局教學狀態 |
| alarm → road → integrity | 辨認城市、敵軍入口、防線生命 | 基地與入口用 0.65 秒鏡頭移動／縮放帶看，生命值以無暗幕的框線標出 | 點繼續閱讀；鏡頭練習開始前恢復總覽並重設操作基準，自動移動不計入練習 |
| camera → start | 觀察戰場，再主動迎敵 | 左鍵平移、滾輪縮放、右鍵環繞；完成後聚焦開波入口 | 三項鏡頭變化都成立才開放開波；首次波由玩家點擊，仍走正式 1.5 秒等待 |
| watch → shot_aim | 護衛隊在轉角攔截；圈住敵人下令射擊 | 五鼠到齊後暫停 EnemyWave／Combat，保留鏡頭與法術操作；聚焦真實射擊牌 | 第一發必須有效命中至少一敵人；空地顯示重試文字且不扣牌，取消後可重選；成功消耗牌後恢復模擬 |
| combat → arrival | 護衛清理殘敵，建築隊帶來材料 | 觀察真實戰鬥與法術；波後對話 | 正式波次及在途攻擊收尾後一次性補足採購金額、發四張塔牌；護衛依正式波次清理 |
| demo：可選的六塔介紹 | 沿窄路觀看敵軍移動、進入射程與承受真實攻擊 | 進入前可直接開始施工；展示自動循環，可略過剩餘塔，也可以點塔或敵人看詳情，鏡頭沿用平移／旋轉／縮放 | 每批至多十四名敵人，敵人與投射物清空後隔 1.5 秒再出一批，重用場地；25 秒無實際攻擊顯示中斷提示，仍能略過。換塔／離場才釋放場地並還原鏡頭 |
| buy_first → place_first | 點城市開店，買哨塔，理解塔牌附帶地塊 | 基地／哨塔商品／手牌；只有指定購買與放置、旋轉、取消 | 成功購買並持牌後等待實際放置；失敗保留牌，沿用正式原因提示；不可先花掉後續練習預算 |
| undo → replace | 撤回有效施工，再換朝向重放 | 頂列回轉箭頭或 Ctrl＋Z；重放時可旋轉、取消 | 成功撤回才前進，原卡返手；重放須與第一次不同朝向。撤回不重領補給、不退已付購物金幣 |
| tower_upgrade | 轉向重放後，立即將補給哨塔疊上原塔 | 選牌，再點哨塔 | 升到二級後可前往商店；若撤回，可改成兩座再繼續 |
| reroll → buy_second → build | 查看下一批商品，加入交叉火力 | 基地／刷新牌／指定商品／持牌；只允許一次教學刷新 | 購買後進入自由部署，立即開放第二波。可保留施工牌，基地升級依實際上陣塔數解鎖。 |
| build | 用迫擊砲、弩砲、兵營完成防線 | 三張補給牌自由合法放置，可取消、旋轉與撤回；暫不購物／開波 | 必須新建獨立塔，不能用疊塔替代數量；五種防禦塔部署完畢即可開第二波；開波前撤回第五座會回到施工指引 |
| upgrade_brief → upgrade → free：第 2 波後 | 看懂基地旁的塔形進度，挑選指揮支援 | 開波時首次參戰的塔各點亮一格。波後打開基地，點硬幣升級，再依達標波次的參戰塔種選一項法術 | 確認升級後交回操作。下一波照常發牌，未用的法術牌可跨波保留 |
| relic_brief → relic_wait：第 3 波後 | 城內送來珍藏，選本局強化 | 先簡短介紹，繼續後交給正式遺物視窗 | 真正取得遺物才完成；介紹期間 API 也拒絕選取／重抽，選擇完成後才進入口流程 |
| entry_brief → entry_wait → entry_done | 新敵軍換方向接近，選道路並補強 | 候選格與原道路預覽，保留鏡頭；玩家自由選有效落點 | 無效落點保持等待；正式 commit 與道路建造完成才說明補防、對空，再回準備期。沒有教學自動落點 |
| event_brief → event_wait：第 5 波後 | 前線特殊狀況，閱讀代價與收益 | 介紹後使用正式事件選項與需要的選塔操作 | 等原事件管理器完成後釋放準備期；第一關事件池只抽兩種既有補給／寶石事件 |
| done：六波正式結算 | 城市建立第一條防線，銜接下一關 | 原勝利結算的重新開始／下一關／主選單 | 保存 tutorial 通關 ID、解鎖 Frontier；隱藏對話與焦點、清除示範與模擬暫停 |

略過引導仍有相同的首波護衛與一次性補給。六塔介紹在建築隊抵達時提供觀看／略過選擇，對話說明日後可從「進度 → 防禦塔 → 觀看攻擊示範」查看。第二波前不常駐重看按鈕。圖鑑展示重用同一套攻擊世界，使用獨立 SubViewport；原關卡持續暫停，返回會保留圖鑑頁面與原鏡頭。

## 波次與經濟

第一波不用塔。鼠群正式 HP 25、速度倍率 1.125，波速 0.8，因此沿路速度為 0.9；五隻分隔 0.25 秒登場，最後一隻出場時首尾前進差約 0.9 格。射擊沿用 70 傷害、半徑 1 格，足以擊殺範圍內的鼠。完整引導此時凍結模擬，提供觀察與重試時間；兩名正式臨時士兵在 (6,2) 攔截漏下的敵人。略過模式即時戰鬥，配置相同。

| 波次 | 正式兵種與數量 | 波次金幣 | 教學目的 |
| --- | --- | --- | --- |
| 1 | 鼠群 5 | 20 | 護衛與射擊 |
| 2 | 士兵 4 | 40 | 觀察第一條防線，守住後選基地升級 |
| 3 | 鼠群 10、快行兵 4 | 45 | 群體傷害；幕末遺物與第二入口 |
| 4 | 飛翼獸 4、士兵 4 | 45 | 新路覆蓋、對空火力 |
| 5 | 重裝兵 1、士兵 6 | 50 | 耐久目標；波後特殊事件 |
| 6 | 重裝兵 2、飛翼獸 4、士兵 6 | 0 | 自由調度防線與法術，正式通關 |

現行售價依哨塔／迫擊砲／弩砲／空舷艇砲／交叉火力／兵營為 **30／50／40／40／50／35**。必要採購為哨塔 30＋交叉火力 50＋首次刷新 2＋保留 10＝92。波一結束補給只補足與 92 的差額，先前擊殺收入及波獎照常入帳；不因重播示範、撤回或重複回呼再次發放。另給哨塔、迫擊砲、弩砲、兵營四張卡，五塔門檻不依賴商店隨機抽牌。後續收入留給玩家補強新路與對空。

第一關專用事件池只引用 `event_02` 與 `event_09`，避免教學末波抽到傭兵事件後再增加五名重裝兵。事件自身、其他關卡的九事件池及報酬都未改。自然戰鬥曾驗證初版後半波壓力過高，因此將 W4–6 調整為上表，並在新路建成後加入明確的補防提醒；失敗輸出保留。

五種 Lv.2 方案都依正式快照與發牌規則運作。預設五塔包含五種類，會提供重火力防線、巫師之塔及補給方案；神射手與兵站則在相應的其他合法塔組合成立。升級硬幣列出效果與發放頻率。舊射擊保留原值，新能力從第三波開始發牌。

## 責任與生命週期

- `TutorialDefinition`／`TutorialCardRecipe`：第一關配方、補給、護衛位置與資金計算。`TutorialSteps` 保存普通對話的轉換與焦點角色，`TutorialDirector` 負責操作政策、真實事件及一次性狀態。
- `TutorialDialogue` 只顯示集中翻譯及回傳帶 revision 的按鈕動作。保留原單側線、淡出底色與動態聚光燈；遮罩讓出上方操作列，暫停時隱藏引導。焦點追蹤實際基地與 UI，商店／手牌進場時等待可見目標。
- `CardPlacement` 與 Shop 共用教學政策，選牌、點放、拖放、數字鍵、旋轉、購買、刷新及升級都經相同守衛；BuildHistory 與開波另接到相同政策。一般關卡沒有政策時沿用原規則。
- `TowerDemonstration` 持有隔離的 Main 戰鬥子樹，正式 TowerMap／Combat／EnemyWave／UnitRange 提供真實數值、路線、攻擊與射程，UnitInspection 共用模型拾取、即時詳情和死亡快照。哨塔／迫擊砲／兵營是一條窄路，弩箭與舷砲為兩條來敵道路，交叉火力是四個入口與中央環路；明確道路端口確保四邊敵軍都進入塔旁射程。展示不連接金幣、通關、圖鑑解鎖或建造歷史。
- 自動循環在原場地等當批敵人與投射物清空才開下一批；換塔、略過及離場釋放整個場地。導航與地塊的 deferred 工作檢查是否仍在場景樹。道路預熱網格由 renderer 釋放；命中火花按所屬戰鬥場景路由；攻擊 ImmediateMesh 保持同一個 RID。TowerShowcase 在圖鑑中持有 viewport，關閉立即停用渲染並還原原本的時間倍率。
- 第一關結算使用普通 RunStatus 下一關路徑，移除教學專用的 TutorialActions 及回選圖交接。正式關卡、解鎖與死亡／漏怪收尾仍由 LevelSession 管理。

## 第一版驗證與限制（整合前紀錄）

實際命令、每案退出碼及 stdout/stderr 保存在 `.godot/test-results/tutorial_campaign/final_regressions.json`；同目錄保留各次 log 及時間戳 JSON。測試入口與短程人工清單見 [tests/tutorial/README.md](../tests/tutorial/README.md)。本次只執行單實例、有界 headless；未啟動 GPU、未匯出 Web。

自然戰鬥 `balance_04.log` 使用固定種子 53130／53131／53132／53133（商店／波次／遺物／事件），真實採購、正常收入再投資，法術依敵人位置施放，沒有直接扣敵人血量或額外金幣。29 項通過，六波後生命依序 20／20／17／14／13／8，最終 10 座塔、38 擊殺、12 漏怪、13 金幣。這份結果提供一條可完成的部署策略；真人的閱讀、布局與施法手感依人工試玩再調。

流程回歸的後五波使用測試傷害縮短等待，測的是正式收尾與事件順序；completion 測試明確觸發勝利以單獨測轉場，完整六波由 intro 與自然戰鬥分別覆蓋。兩者不混用為平衡證據。自動進度寫在 `.godot/test-results/`，不清除玩家存檔。

原始 `flow_01` 的測試型別推斷錯誤、`flow_02` 的首法術拒絕預覽錯誤已修正；自然戰鬥 `balance_01`～`balance_03` 的失敗保持原樣。匯入仍有 Safe save 與退出 ObjectDB 警告，不能只用退出碼代表無警告；最終回歸結果另記於下表。

| 本次檢查 | 結果 |
| --- | --- |
| 完整第一關流程 | PASS，94 checks，`flow_04.log` |
| 略過、升級分支、輸入、雙語三尺寸 | PASS，137 checks，`variants_04.log` |
| 正式入口、重玩、下一關、主選單 | PASS，15 checks，`completion_02.log` |
| 原焦點幾何、共用商店／法術／拖放／目錄 | PASS，failures=0；拖放用下方實際時間命令 |
| 撤回／右鍵／特殊事件 | PASS，19／11／295 checks |
| 既有跨關卡 result_actions | FAIL，兩項；Bridge 原始資料錯誤與舊末關假設，見下方 |
| 中英 translation 與 CSV | PASS，1292 個語言值逐項一致，`data_checks.log` |
| 六波自然戰鬥 | PASS，29 checks，`balance_04.log` |
| GPU／Web／混音／真人難度 | NOT RUN，按人工清單短程驗收 |


### 失敗判讀與最小復驗

`drag_final.log` 有四項動畫時間失敗。卡牌搖動及拒絕閃爍讀取 `Time.get_ticks_usec()`（`card_view.gd`、`card_preview.gd`），原回歸等待 SceneTreeTimer；批次的 `--fixed-fps 60` 讓模擬時間走得比實際時間快，檢查時動畫尚未結束。相同產品及原測試不修改，以 `--max-fps 60` 重跑得到 `drag_realtime.log`，failures=0。命令如下：

```powershell
& '.godot/base-page-test/Godot_v4.7.2-stable_win64_console.exe' --headless --path . --max-fps 60 --quit-after 1800 --log-file 'D:/games/begins-with-a-road-routing/.godot/test-results/tutorial_campaign/drag_realtime.log' res://tests/cards/card_drag_placement.tscn
```

`results_final.log` 的原跨關回歸停在 Frontier → Bridge。唯讀獨立讀取 `scenes/maps/bridge.tscn` 得到 Start2 在 `(37,0,0)`，tile ID 為 0；`TerrainLayout.read()` 要求端點地塊大於 0，因此回報「起終點 Endpoints/Start2 必須放在道路地塊上」，正式載入拒絕。場景、讀取器及 Bridge Level 的工作檔 blob 與開始 HEAD 完全相符：`ddcad8c6…`／`eb5f3fbd…`／`7205988b…`。這是既有關卡資料缺陷。該舊測試另將 Bridge 當作最後關卡；目前目錄還有 Highroad 與 Lantern Pass，這個假設需要後續改為實際目錄尾端。本輪只更新第一關結算斷言，保留後半原失敗，沒有藉改預期掩蓋載入問題。

第一關 → Frontier 由新的正式入口測試實際點擊 NextLevel 完成，15 項全通過。Bridge 地塊修正及舊跨關測試更新列為獨立後續，不改動使用者後續地圖。最小復驗為上述 `data_checks.gd` 的 TerrainLayout 讀取，或單獨執行 `--headless --path . --fixed-fps 60 --quit-after 6000 --script res://tests/levels/result_actions.gd`，原始輸出在 `results_final.stdout.txt`／`results_final.stderr.txt`。

正式回歸有些行程退出時仍列出 ObjectDB／resources still in use；完整流程、正式轉場、撤回、右鍵與事件的本次 stderr 為空。警告只記錄為待查清理問題，沒有用它推論 GPU 或整機穩定性。

## 2026-11-30 試玩修訂與凍結調查

目前已修正可重現的資源與離場問題，兩次玩家凍結的原生根因仍未確認。玩家補充：兩次都從 Godot 執行；一次在哨塔展示久留後畫面凍結，另一次在第二波準備、部署原有卡牌後購買並放置側舷砲，先凍結再自行退出。尚無足夠時間資料將個別日誌與兩次操作一對一配對。

執行前已保存 `user://logs` 五份原始檔到 `.godot/test-results/tutorial_revision/incidents_20261130_151856/`；`manifest.json` 記錄原路徑、UTC 時間、Asia/Taipei 時區、大小與 SHA256。原始資料保留本機。15:07／15:12／15:16 附近的日誌包含 `nvoglv64.dll` 原生堆疊，Godot 為 4.7.2 `ed1daf0bf`，NVIDIA 610.62／RTX 4060 Laptop／OpenGL Compatibility。可確認失敗進入原生繪圖路徑；這些位址沒有符號資訊，無法指定為某個 shader、特效或驅動缺陷。沒有找到可分析的既有 dump，也沒有完整 Windows 事件證據可對齊。

| 發現／狀態 | 觸發與程式依據 | 原始證據、影響與替代解釋 | 修正與驗證 |
| --- | --- | --- | --- |
| 預熱網格跨展示存活：已重現，可信度高 | `scripts/navigation/visualization/road_flow_renderer.gd:34` 把 resident 加到外部相機，舊版沒有離場清理 | `warmup_before.log` 直接載入 HEAD 8d0b649 的原腳本，連續開關後相機殘留數為 `[1,2,3,4]`。會增加渲染物件與持有材質，但無法解釋單次久留就當機 | renderer 記住並在退出時釋放 resident，使用獨立的預熱材質；新測試六次重建都回到原節點數 |
| deferred 更新在場景移除後仍執行：已重現，可信度高 | `scripts/navigation/portal_map.gd:108`、`scripts/map/tile/appearance/tile_appearance.gd:26`、`scripts/map/tile/appearance/tile_visuals.gd:97` | `demonstrations1.log` 在剛開啟圖鑑展示就關閉時出現 detached global_transform 錯誤，離場後還可能建立導航／網格。此為腳本生命週期錯誤，與 NVIDIA 原生當機尚未建立因果 | 共用更新入口及預熱回呼檢查場景樹／刪除狀態；相同立即關閉流程不再產生這些錯誤 |
| 未準備貼圖決定 shader 工作量：原始碼支持，GPU 故障因果待驗證 | `assets/shaders/road_flow.gdshader:12`；原版 shader 直接從貼圖讀取迴圈次數，預熱 resident／清空資料時也會使用這份材質 | 原版預熱或清空時沒有路線貼圖，且未驗證行索引與資料容量。這是非法資料存取的風險；尚未證明是事故堆疊來源 | 新增 data_ready、有限數值、紋理尺寸／行索引／迴圈容量與 phase 索引檢查；正常寬路仍依實際容量顯示完整資料，未硬砍成 48 段 |
| 命中火花共用單一 current：已由程式與隔離測試確認 | `scripts/combat/rendering/hit_sparks.gd:66` | 舊示範覆蓋主關卡 current，關閉後清成 null；會讓正式戰鬥特效遺失／跨場景送錯，沒有原生當機證據 | 依來源節點的戰鬥場景查找 WeakRef registry，關閉只移除自己的 renderer；兩個世界的命中粒子互不污染 |
| 每幀建立攻擊 Mesh：已確認的配置負擔 | `scripts/combat/rendering/attack_visuals.gd:39` | 原版有攻擊時每幀 ImmediateMesh.new()；本次舊哨塔 headless 120 秒久留的節點／資源已趨穩，這是反對「CPU 資源持續漏出」的證據 | 保留同一個 Mesh／RID，更新 surfaces；閒置隱藏並清空。測試驗證跨循環仍是同一個 RID，不把這項優化當作已證明的當機修復 |

### 受控實驗與結果

所有原始失敗保留在 `.godot/test-results/tutorial_revision/`。第一輪新測試的兩個測試錯誤也保留：把正式 combat.elapsed 誤當成應從 0 開始，以及把回傳 void 的 undo 當成 bool；已改為比對進入前的 elapsed 與撤回可用性／結果。正式程式的離場錯誤另行修正，沒有用調整斷言略過。

| 實驗 | 假設、變因、指標、停止條件 | 結果 |
| --- | --- | --- |
| 舊哨塔久留 | HEAD 邏輯，僅 headless；7200 個固定 60 fps 模擬幀，觀察存活敵軍、節點、物件、資源、RAM，9000 幀上限 | `baseline_linger.log`，約 20 秒後敵人清空，50–120 秒節點 887、資源 1215 穩定；沒有邏輯凍結，無 GPU 推論 |
| 預熱存活對照 | 保持相機不變，只輪換 renderer 的舊／新實作，觀察移除後相機子節點 | 舊版 `[1,2,3,4]`；修正後每輪回到基準 |
| 六塔循環 | 每塔一次暖機後再四輪，固定展示波表與 seed 91573，比較無敵人／無投射物的同一狀態；總幀數與 90 秒 watchdog 有界 | `demonstrations4.log` 201 項通過；六種塔各自節點數固定、資源數 1217，RAM 有小幅配置波動，未見逐輪節點／資源成長。此為短程 headless，未量測長時 VRAM |
| 使用者授權的一次 GPU 短測 | 單視窗 OpenGL 哨塔展示；每秒 flush JSONL，8／20 秒擷取畫面；外部程序 30 秒硬上限，不自動重跑 | `gpu_sentry_once.log`、`render_1796024540/trace.jsonl`：啟動後記錄至 26.009 秒、第三批敵人，資源數 1215。引擎視訊記憶體暖機後約 196.25 MB，兩次空場 RAM 都是 120768072 bytes。未新增原生崩潰紀錄，但外部 watchdog 先結束程序，沒有 COMPLETE 標記，因此記為「短測未重現／有界中止」，不列 PASS |

GPU 圖片已檢視窄路、移動敵軍、射程與對話。其後另調整了對話框縮小順序、交叉火力道路端口和暫停中詳情淡入，這些調整由 headless 驗證；依單次授權沒有再啟動渲染。其他塔、圖鑑畫面、側舷砲建造與長時間 GPU 仍未驗收。30 秒限制包含引擎啟動，實際場景觀察時間約 26 秒。

共用回歸：正式單位檢視 101、撤回 19、結算轉場 15 全通過；地塊落地、指揮法術與道路流線邏輯通過。原 `tests/menus/progress_page.gd` 有五項 PNG 圖示假設失敗：五種精銳／支援敵人使用既有 SVG 或沿用舊兵種圖示。該測試、ProgressCatalog、TroopCatalog 與兵種資源均和起始 HEAD 一致，本次保留失敗，未修改圖示規格。部分測試仍有 ObjectDB／resources 退出清理警告，沒有將它們認定為當機根因。匯入的使用者 Editor 設定 Safe save 警告亦保留，未更改系統權限。

### 最小復驗與後續擷取

自動回歸使用 4.7.2，逐一執行，日誌請給不同檔名：

```powershell
$godot = '.godot/base-page-test/Godot_v4.7.2-stable_win64_console.exe'
& $godot --headless --path . --fixed-fps 60 --quit-after 60000 res://tests/tutorial/demonstrations.tscn
& $godot --headless --path . --fixed-fps 60 --quit-after 18000 res://tests/tutorial/intro.tscn
& $godot --headless --path . --fixed-fps 60 --quit-after 18000 res://tests/tutorial/variants.tscn
& $godot --headless --path . --max-fps 60 --quit-after 1800 --script res://tests/levels/unit_inspection.gd
& $godot --headless --path . --max-fps 60 --quit-after 1800 --script res://tests/tutorial/completion_flow.gd
```

`tests/tutorial/render_probe.tscn` 是後續人工擷取入口，可在 Inspector 選「Sentry demonstration」或「Broadside preparation」。後者隔離存檔後在第二波準備放一張正式側舷砲配方，前者直接進哨塔展示。場景在約 27 秒提出退出；若要執行，沿用外部程序 30 秒 watchdog，記錄截止方式。這個入口不會自動重跑，也沒有自動擴大到其他 GPU 實驗。

原生凍結若再發生，最有價值的第一份資料是**該次 trace.jsonl 連同 Godot 原始 log**：先複製到有時間戳的新資料夾，再重新啟動 Godot。JSONL 的最後一筆指出當時階段、存活敵軍、循環與資源狀態，Godot log 保留版本、渲染器及原生堆疊。請同時記錄是否購買／放置、選哪張地塊配方與旋轉方向、是否旋轉相機，以及畫面凍結或整機無回應；這些能決定下一次只切換哪一個變因。若有 WER dump，保留原檔供符號化分析，不上傳私人系統紀錄。

本輪最後補充驗證：`intro_final.log` 95 項通過；`variants_final2.log` 138 項通過，包含修正英文 960×540 長文切換瞬間超出畫面的問題。`broadside_purchase.log` 21 項通過，實際從正式 Shop 扣款買入側舷砲，再放置／撤回；第一版購買 fixture 保留了教學首購強制商品，造成 `demonstrations_final.log` 的 15 項連鎖失敗。改為走真正的略過模式 `after_wave()`，正確解除強制商品後通過，沒有修改商品價格或正式購買規則。`translations_final.log` 的 1300 個語言值均與 CSV 一致。

GPU 單次實驗的實際外部停止方式如下，僅作後續獲准時的手動復驗參考，本輪不再執行：

```powershell
$probeExe = (Resolve-Path '.godot/base-page-test/Godot_v4.7.2-stable_win64_console.exe').Path
$probeArgs = @('--path','D:/games/begins-with-a-road-routing','--rendering-method','gl_compatibility','--rendering-driver','opengl3','--resolution','1280x800','--max-fps','60','--log-file','D:/games/begins-with-a-road-routing/.godot/test-results/tutorial_revision/gpu_sentry_once.log','res://tests/tutorial/render_probe.tscn')
$probeProcess = Start-Process -FilePath $probeExe -ArgumentList $probeArgs -WorkingDirectory $PWD -WindowStyle Hidden -PassThru
if (-not $probeProcess.WaitForExit(30000)) {
    Stop-Process -Id $probeProcess.Id -Force
    Write-Output 'WATCHDOG_STOP; no retry'
}
```

重跑前先換新日誌檔名，避免覆寫已有證據。計時器只終止該次建立的程序；本次 GPU 圖片／JSONL 沒有上傳，Git 仍停在起始 `8d0b64911b586b722a1700fc15dbc44ecd5a57f7`，全部產品修正與診斷改動留在未提交工作樹。

最終整套 `demonstrations_final2.log`：**213 checks、0 failures、exit 0**，包含六塔循環、四向路線、正式敵軍／塔點選、圖鑑 SubViewportContainer 實際滑鼠轉送、暫停時詳情淡入、第二波補給牌部署後的正式側舷砲購買／放置／撤回，以及預熱物件清理。前述 201 項是加入完整商店復驗與圖鑑點選前的中間版本；以本次 213 項為最終結果。`git diff --check` 通過；沒有提交、推送或操作其他工作樹／stash。

## 2026-11-30 正式模型與塔種特性追修

前版展示使用 `TilePreset.new()`，空塔體配方讓多格塔回退到舊的單格外觀；Main 原型場景也保留舊起終點。現在 `TowerDemonstration.setup()` 複製 `TowerDefinition.first_tile_preset()`，保留塔體、朝向與模型偏移，只清除附帶施工道路，由示範場安排窄路；出生點／基地直接實例化正式 `start_point.tscn`／`goal_point.tscn`，沿用營帳與城堡。塔價、傷害、射速及對空能力均使用原資料。

- 迫擊砲：六名密集士兵（每批兩名、間隔 0.25 秒）、四名獵犬、四名飛行獸，分三輪依序重複。對話下方標示目前組別；讓玩家比較範圍命中、砲彈飛行時間與對空限制。可以隨時略過，不強迫等完整三輪。
- 兩座弩箭分別縱向與橫向部署。順著來路的弩箭能沿路射擊完整五格，橫向的弩箭只在道路交會處覆蓋一格。玩家可以分別點選兩座塔查看實際射程。道路端口明確連接，避免敵人由相鄰格抄近路。
- 舷砲：船身轉向 90 度，兩路士兵各沿一側砲口的縱深射界接近；保留飛行目標。
- 兵營：地面士兵受護衛攔截，飛行獸越過防線；說明需要對空防禦塔協助。交叉火力維持四向圍路，哨塔讓飛翼獸在第 10 秒入場，與先到的士兵錯開。

教學與「進度 → 防禦塔」使用同一展示程式與雙語文案。每輪先清完敵人及投射物，再等 1.5 秒，迫擊砲依序輪替三組敵人；不寫正式經濟或通關進度。

驗證日誌位於 `.godot/test-results/tutorial_revision/`。單程序依序執行：

```powershell
& .godot/base-page-test/Godot_v4.7.2-stable_win64_console.exe --headless --path . --fixed-fps 60 res://tests/tutorial/demonstrations.tscn --quit-after 40000 --log-file D:/games/begins-with-a-road-routing/.godot/test-results/tutorial_revision/demo_models_02.log
& .godot/base-page-test/Godot_v4.7.2-stable_win64_console.exe --headless --path . --fixed-fps 60 res://tests/tutorial/variants.tscn --quit-after 16000 --log-file D:/games/begins-with-a-road-routing/.godot/test-results/tutorial_revision/demo_models_variants.log
```

`demo_models_02.log`：240 項全部通過，包括六塔模型場景路徑及實體占格、正式營帳／城堡、迫擊砲三組兵種與同幀多目標傷害、飛行組無傷通過、弩箭來敵路段覆蓋差異、舷砲兩側實際傷害、兵營飛行組、點選詳情與暖機後四輪節點／Resource 數量持平。迫擊砲先暖完三種兵，再取穩定樣本。`demo_models_variants.log`：138 項通過，包含中英六塔說明在 1280×800、960×540、800×600 的對話邊界。`demo_models_translations.log`：CSV 與匯入資源逐值比對，1306 個語言值一致。

保留 `demo_models_01.log` 的三項失敗：正向弩箭道路原先少涵蓋最近一格，已補到完整四格；新四路場景的第一名敵人被對話框遮住，點選測試改由真實可拾取且不被介面遮擋的模型選擇目標，保留正式滑鼠輸入路徑。匯入 exit 0，仍有使用者設定無法寫入的 Safe save 訊息；測試退出仍有 ObjectDB／Resource 清理警告。此次沒有執行 GPU 或 Web，畫面遮擋、美術比例與動畫仍需人工查看，不以 headless 結果判定先前原生凍結已排除。未 commit／push。
