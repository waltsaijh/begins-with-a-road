# 第一關：雲海警報

2026-11-30，本機實作基於 `experiment/routing-sandbox` 的 `fe4e254`，未 commit／push。開始時已有的 `assets/data/levels/frontier.tres` 使用者修改原樣保留。第一關保留 `tutorial` 存檔 ID，正式通關後解鎖 Frontier；兩幕、六波，防線生命 20，沿用晨光與原折線道路。

Godot 開啟 `scenes/levels/first_campaign.tscn`，按 **F6** 即可開始完整試玩。這是正式 LevelSession 的入口，會保存通關進度；自動測試才使用隔離存檔。F5 仍可由選關的「第一關：雲海警報」進入。每次進關與重玩都可選完整引導或略過引導。

## 原卡關原因與資料修正

舊 `TutorialDirector.setup()` 將每次 `shop.rerolled` 都連到 `Stage.BUY_NEW`。買下交叉火力後，`_on_purchased()` 解除購買及刷新規則、進入 PRACTICE，卻留下這條連線。因此玩家尚未放牌就刷新，會重新進入購買步驟；舊流程也沒有根據已持有的牌恢復狀態。原 `assets/data/tutorial/intro.tres` 的交叉火力另有固定 `price = 13`，三張起始牌保存 3／14／11 等歷史價格，與現行正式售價分離。

目前只有 `reroll` 步驟接受刷新並推進。必要商品購入後記住實際卡牌；`buy_first`／`buy_second` 也會檢查手牌，已持牌直接進放置步驟。商店出現另一張同種商品不會改變任務。`TutorialCardRecipe` 只保存 Tower 與 TilePreset，經 `BuildCard.from_parts()` 取得官方價格，沒有價格欄位。實際交易、扣款、放置與發牌仍由原系統負責。

## 流程表

正式中英文全文集中在 `assets/translations/card_names.csv` 的 `campaign.*`，以下列出每段劇情、玩家操作與狀態恢復規則。對話標題與長文分開；一般介紹按繼續，操作步驟等待成功事件。

| 步驟／進入條件 | 副官的目的與玩家學習 | 聚光燈／允許操作 | 完成條件、恢復與離開清理 |
| --- | --- | --- | --- |
| mode：正式入場 | 選完整引導或略過；同一套戰鬥與補給 | 模式按鈕，保留上方暫停／設定 | 選完只前進一次；重玩重新選，沒有跨局教學狀態 |
| alarm → road → integrity | 陌生隊伍接近；辨認城市、敵軍入口、防線生命 | 依序追蹤基地、入口、生命顯示；繼續 | 對話 revision 拒絕舊回呼，切段重建按鈕與焦點 |
| camera → start | 觀察戰場，再主動迎敵 | 左鍵平移、滾輪縮放、右鍵環繞；完成後聚焦開波入口 | 三項鏡頭變化都成立才開放開波；首次波由玩家點擊，仍走正式 1.5 秒等待 |
| watch → shot_brief → shot_aim | 護衛隊在轉角攔截；圈住敵人下令射擊 | 五鼠到齊後暫停 EnemyWave／Combat，保留鏡頭與法術操作；聚焦真實射擊牌 | 第一發必須有效命中至少一敵人；空地顯示重試文字且不扣牌，取消後可重選；成功消耗牌後恢復模擬 |
| combat → arrival | 護衛清理殘敵，建築隊帶來材料 | 觀察真實戰鬥與法術；波後對話 | 正式波次及在途攻擊收尾後一次性補足採購金額、發三張塔牌；護衛依正式波次清理 |
| demo：建築隊介紹六塔 | 在花費金幣前看懂每座塔的射程、朝向與攻擊 | 每座都放入正式模型與少量目標；提供轉向、重播、繼續 | 觀察到實際傷害才開放繼續；20 秒沒有成功攻擊顯示重播提示。每次換塔／重播先中止前個實例，完成六塔返回原鏡頭 |
| buy_first → place_first | 點城市開店，買哨塔，理解塔牌附帶地塊 | 基地／哨塔商品／手牌；只有指定購買與放置、旋轉、取消 | 成功購買並持牌後等待實際放置；失敗保留牌，沿用正式原因提示；不可先花掉後續練習預算 |
| undo → replace | 撤回有效施工，再換朝向重放 | 頂列回轉箭頭或 Ctrl＋Z；重放時可旋轉、取消 | 成功撤回才前進，原卡返手；重放須與第一次不同朝向。撤回不重領補給、不退已付購物金幣 |
| reroll → buy_second → place_second | 查看下一批商品，加入交叉火力 | 基地／刷新牌／指定商品／持牌；只允許一次教學刷新 | 購買成功立即進持牌放置；嘗試刷新不扣款、不回購買；成功放下才進五塔部署，解除保證商品過濾 |
| build | 用迫擊砲、弩砲、兵營完成防線 | 三張補給牌自由合法放置，可取消、旋轉與撤回；暫不購物／開波 | 必須新建獨立塔，不能用疊塔替代數量；首次五塔快照成立進升級說明 |
| upgrade_brief → upgrade → upgrade_done | 城內可以調派指揮支援 | 基地與符合快照的升級硬幣，玩家自行選一項 | 原 `accept_upgrade` 成功才推進；實際效果與發牌節奏來自 BaseUpgrades。解除必修交易、建造與開波限制 |
| free → new_spell_brief → new_spell_aim | 收到新的指揮法術，選擇出手時機 | 第一個新法術出現且場上有敵人時暫停，聚焦該張牌 | 讀實際卡牌與升級分支；施放成功或「稍後再用」恢復。取消保留卡牌，後續法術遵循正式道路外合法瞄準 |
| relic_brief → relic_wait：第 3 波後 | 城內送來珍藏，選本局強化 | 先簡短介紹，繼續後交給正式遺物視窗 | 真正取得遺物才完成；介紹期間 API 也拒絕選取／重抽，選擇完成後才進入口流程 |
| entry_brief → entry_wait → entry_done | 新敵軍換方向接近，選道路並補強 | 候選格與原道路預覽，保留鏡頭；玩家自由選有效落點 | 無效落點保持等待；正式 commit 與道路建造完成才說明補防、對空，再回準備期。沒有教學自動落點 |
| event_brief → event_wait：第 5 波後 | 前線特殊狀況，閱讀代價與收益 | 介紹後使用正式事件選項與需要的選塔操作 | 等原事件管理器完成後釋放準備期；第一關事件池只抽兩種既有補給／寶石事件 |
| done：六波正式結算 | 城市建立第一條防線，銜接下一關 | 原勝利結算的重新開始／下一關／主選單 | 保存 tutorial 通關 ID、解鎖 Frontier；隱藏對話與焦點、清除示範與模擬暫停 |

略過模式省去必要操作鎖與逐段對話，保留第一波護衛、每波射擊、一次性金幣與三張塔牌。波一後，兩種模式均可在準備期由副官的「重看塔種」開啟六塔展示；重看有「返回戰場」。

## 波次與經濟

第一波不用塔。鼠群正式 HP 25、速度倍率 1.125，波速 0.8，因此沿路速度為 0.9；五隻分隔 0.25 秒登場，最後一隻出場時首尾前進差約 0.9 格。射擊沿用 70 傷害、半徑 1 格，足以擊殺範圍內的鼠。完整引導此時凍結模擬，提供觀察與重試時間；兩名正式臨時士兵在 (6,2) 攔截漏下的敵人。略過模式即時戰鬥，配置相同。

| 波次 | 正式兵種與數量 | 波次金幣 | 教學目的 |
| --- | --- | --- | --- |
| 1 | 鼠群 5 | 20 | 護衛與射擊 |
| 2 | 士兵 4 | 40 | 觀察第一條防線、收到升級法術 |
| 3 | 鼠群 10、快行兵 4 | 45 | 群體傷害；幕末遺物與第二入口 |
| 4 | 飛翼獸 4、士兵 4 | 45 | 新路覆蓋、對空火力 |
| 5 | 重裝兵 1、士兵 6 | 50 | 耐久目標；波後特殊事件 |
| 6 | 重裝兵 2、飛翼獸 4、士兵 6 | 0 | 自由調度防線與法術，正式通關 |

現行售價依哨塔／迫擊砲／弩砲／空舷艇砲／交叉火力／兵營為 **30／50／40／40／50／35**。必要採購為哨塔 30＋交叉火力 50＋首次刷新 2＋保留 10＝92。波一結束補給只補足與 92 的差額，先前擊殺收入及波獎照常入帳；不因重播示範、撤回或重複回呼再次發放。另給迫擊砲、弩砲、兵營三張卡，五塔門檻不依賴商店隨機抽牌。後續收入留給玩家補強新路與對空。

第一關專用事件池只引用 `event_02` 與 `event_09`，避免教學末波抽到傭兵事件後再增加五名重裝兵。事件自身、其他關卡的九事件池及報酬都未改。自然戰鬥曾驗證初版後半波壓力過高，因此將 W4–6 調整為上表，並在新路建成後加入明確的補防提醒；失敗輸出保留。

五種 Lv.2 方案都依正式快照與發牌規則運作。預設五塔包含五種類，會提供重火力防線、巫師之塔及補給方案；神射手與兵站則在相應的其他合法塔組合成立。引導讀取玩家實際取得的新牌與升級說明，舊射擊保留原值，從下波開始發新牌。

## 責任與生命週期

- `TutorialDefinition`／`TutorialCardRecipe`：第一關配方、補給、護衛位置與資金計算。`TutorialSteps` 保存普通對話的轉換與焦點角色，`TutorialDirector` 負責操作政策、真實事件及一次性狀態。
- `TutorialDialogue` 只顯示集中翻譯及回傳帶 revision 的按鈕動作。保留原單側線、淡出底色與動態聚光燈；遮罩讓出上方操作列，暫停時隱藏引導。焦點追蹤實際基地與 UI，商店／手牌進場時等待可見目標。
- `CardPlacement` 與 Shop 共用教學政策，選牌、點放、拖放、數字鍵、旋轉、購買、刷新及升級都經相同守衛；BuildHistory 與開波另接到相同政策。一般關卡沒有政策時沿用原規則。
- `TowerDemonstration` 在同一光照世界建立隔離的 Main 戰鬥子樹，移除手牌、商店、額外光照、雲與覆蓋 UI。正式 TowerMap、Combat、EnemyWave 與 UnitRange 提供模型、實際傷害和射程；目標保留正式 HP／標籤，停步供觀察。展示沒有 LevelSession 與經濟／通關／圖鑑連線，塔數、道路、手牌、撤回、金幣均隔離。
- 示範結束、重播、換塔、返回及離場都 abort 波次、清除投射物、移除整個實例並恢復原鏡頭；對話凍結只記錄及恢復本局 Wave／Combat 的 process_mode。各次 await 的測試有時間界限，正式示範以狀態輪詢運行。
- 第一關結算使用普通 RunStatus 下一關路徑，移除教學專用的 TutorialActions 及回選圖交接。正式關卡、解鎖與死亡／漏怪收尾仍由 LevelSession 管理。

## 驗證與限制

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
