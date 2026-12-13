# 精銳與支援敵人第一版

新增兵種已由 TroopCatalog 自動納入波次編輯器、正式戰鬥、單位檢視、敵軍情報與進度圖鑑。正式關卡的波表沒有改動；先在獨立試驗場確認數值，再決定替換哪些後期波次。所有移速均為波次基礎移速的倍率。

| 兵種 | 生命 | 初始護盾 | 移速 | 外觀與能力 |
| --- | ---: | ---: | ---: | --- |
| 精銳士兵 | 200 | 0 | 1.0 | 士兵原模型換藍色戰袍；其餘戰鬥與選路參數相同 |
| 精銳重裝兵 | 400 | 200 | 0.45 | 重裝兵原模型換暗紅甲；保留迎向火力的選路及近戰 |
| 大型飛翼獸 | 180 | 0 | 1.0 | 飛翼獸原模型變深色、模型放大至 1.4 倍；飛行高度與對空規則不變 |
| 號角手 | 200 | 0 | 0.85 | 每 5 秒停步吹奏 0.8 秒；結束時，2.5 格內其他敵人移速 +40%，持續 2 秒 |
| 老鼠收藏家 | 600 | 0 | 0.7 | 每 6 秒停步開籠，0.4 秒後開始放鼠，每隔 0.16 秒一隻、共 5 隻，最後收勢 0.3 秒。死亡時另放 5 隻 |
| 原鼠群 | 25／隻 | 0 | **1.125** | 原有五隻成群、共用路線、獨立生命規則維持 |

前五者的資料在 `assets/data/troops/` 對應的 `elite_soldier.tres`、`elite_heavy.tres`、`large_winged.tres`、`horn_player.tres`、`rat_collector.tres`。號角與鐵籠參數展開 Resource 的 Abilities 即可調整。Troop 的移速 Inspector 步長改為 0.025，可精確編輯 0.45／1.125。前三者生命、盾、速度依使用者指定；支援兵的速度、半徑、冷卻、增幅與召喚節奏是本版試玩起點。

## 技能與生命週期

- 冷卻以兩次開始施法之間計時；首次施法前也等待完整冷卻。停止移動只持續該次施法，結束後沿原 waypoint 接續；不重新尋路。
- 號角只在前搖結束的一次查詢中選取範圍內可受攻擊的其他敵人，含飛行敵人，不加速自己。之後走入範圍不會得到加速；離開範圍也保留剩餘秒數。短暫金色擴散圈是回饋，並非持續領域。
- 號角與偵查兵痕跡分開到期，實際速度取最強效果、不相乘疊加。同類號角可刷新時長；偵查兵不能把號角延長成永久加速。
- 癱瘓期間技能時鐘與手勢暫停；遊戲暫停及倍速沿用遊戲時間。沒有 await、Timer 或離場後待執行的召喚回呼。
- 鐵籠每次只加入一隻實體鼠，不會再展開鼠群的 cohort_size。每名收藏家的召喚鼠最多同時 10 隻，全場最多 30 隻；達上限不開始新施法，施法中也逐隻再次驗證。慢幀每次 update 最多放出一隻，保留出籠間距及收勢，避免一次補出整群。
- 鼠由鐵籠門口做 0.32 秒跳出動畫，落至收藏家當下的道路位置後才行走。遊戲邏輯始終留在道路上，視覺位移不參與尋路。
- 召喚鼠取得獨立 ID，複製收藏家目前位置至基地的既定剩餘路徑。它們計入 EnemyWave 的 alive／spawned／total 與結算；收藏家死亡、抵達基地或中止波次後不能繼續放鼠，已出籠的鼠仍須處理。
- 普通敵人（包含收藏家）保留擊殺 1 金幣；召喚鼠 `kill_gold=0`，仍受傷、算擊殺、可傷害基地。每波清波獎勵維持原規則。

## 模型與資料流

號角手與收藏家透過 Blender MCP 製作，沿用目前 Art G 士兵的身體／靴子幾何，再製作持物手臂、真實開口的大號角及可開門鐵籠。來源、交換 GLB、遊戲 wrapper 分開；原九種敵人的資產未被重建。

- 來源與重建：`tools/assets/blender/elite_enemies/build.py`、兩份 `.blend`、`model-spec.md`。
- 遊戲資產：`assets/models/enemies/elite/`；`tools/assets/build_elite_enemies.gd` 僅烘焙這五種外觀。
- 沿用現行 `enemy_muted.gdshader` 與共享 Art G 材質，每個活動分件一個 surface；沒有新增逐敵人材質實例或 shader 變體。
- 步行沿用 `miniature_enemy.gd`。`support_enemy.gd` 直接從技能進度取樣號角角度／伸縮與鐵籠門角度，與技能凍結、中斷及結束一致。Blender 的同款 Cast 時間軸供來源檔預覽，遊戲不另播獨立計時的 AnimationPlayer。
- Wave 擁有召喚單位；Ability 只擁有單次施法時鐘；Renderer 擁有顯示模型。波次中止先關閉 active，再刪除實體，避免刪除回呼誤觸結算。

## 如何試玩

在 Godot 開啟 `tests/enemies/elite_playground.tscn`，按 **F6**。可選全部新敵人、號角觀察、鐵籠觀察與精銳壓力波。預設「觀察模式」讓塔停止攻擊，以便拉近看動作；取消勾選即可測實戰。點基地購塔，再按工具面板「開始這波」或原開波標記。重開測試會重置獨立關卡；F8 離開。

試驗場有 100 金幣、長道路且基地不因漏怪失敗。遭遇紀錄寫入 `.godot/test-results/enemies/elite-playground/progress.cfg`，離場恢復原正式進度；測試場不會改寫正式波表。原有 `tests/enemies/intelligence_playground.tscn` 也可選這五種，單獨查看情報與旋轉模型。

驗收時建議依序觀察：號角停步→號角抬起／伸縮→金色擴散圈→附近敵人加速→兩秒後回復；收藏家停步→開門→五隻鼠逐一跳出→關門→恢復行走。在出第二隻鼠前擊殺收藏家，應只留下已出籠的鼠。

## 驗證紀錄

主要回歸：`tests/enemies/elite_enemies.tscn`；一般遊戲時鐘整合：`tests/enemies/elite_playground.tscn -- --verify`。引擎為本機 Godot 4.7.2，以 headless／單實例、有界幀數執行，APPDATA 指向 `.godot/spell-feel/user`。

```powershell
godot --headless --path . --max-fps 60 --quit-after 900 tests/enemies/elite_enemies.tscn
godot --headless --path . --max-fps 60 --quit-after 1000 tests/enemies/elite_playground.tscn -- --verify
godot --headless --path . --max-fps 60 --quit-after 1800 --script res://tests/levels/coin_feedback.gd
```

Blender 已檢查兩種手勢、模型開口、封閉幾何與連續重建的物件／材質數。Godot headless 支持資料、邏輯與節點接線正確，不能代替實際 GPU 畫面／Web 效能驗收。原始日誌留在 `.godot/elite-*.log`，不納入版本控制；初次圖示尚未匯入的編輯器訊息與測試初版型別錯誤也保留。

本輪結果：新敵人整合回歸 **89 checks，failures=[]**；試驗場一般遊戲時鐘驗證 `cast/haste/summon/valid=true`；金幣回饋 **29 checks，failures=0**。最後一輪新敵人回歸與模型烘焙正常退出；部分較早行程及 editor import 仍出現既有退出清理／Safe save 訊息，未調整系統或防毒設定。

舊 `tests/synergy/combat.tscn` 在「scout marks the tile it stands on」失敗，48 checks 後因空 `_layers` 索引中止該段。原因是它呼叫 `EnemyAbilities.advance(0)`，而目前及 HEAD 的共同實作只在 `active_delta > 0` 時更新技能。以 HEAD 的 Enemy／EnemyAbilities 複本執行同一舊測試，失敗相同；僅在 `.godot/elite-baseline/combat_positive_delta.gd` 診斷副本把零步長換成 0.001 秒後，60 checks 全數通過。這不是原回歸已通過，未改寫正式測試或預期。原始、HEAD 比較與診斷日誌分別為 `.godot/elite-existing-combat.log`、`.godot/elite-head-combat.log`、`.godot/elite-combat-positive-delta.log`。

另執行 `tests/enemies/troop_resources.tscn`：前段資源檢查未報錯，但舊斷言要求 Soldier 使用 batched grunt，在第 130 行失敗，並於第 138 行以空 gpu_model 索引中止，故不能算整份通過。HEAD 的 soldier.tres 已指向 Art G 分件場景且沒有 gpu_model；本輪未更換普通 Soldier 的外觀路徑。此測試仍需要獨立 GPU fixture 與目前場景模型分開驗證，本輪保留原檔及 `.godot/elite-troop-resources.log`。
