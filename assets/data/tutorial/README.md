# 第一關資料設定

第一關「雲海警報」使用 `assets/data/levels/tutorial.tres`，共兩幕、六波。存檔 ID 仍為 `tutorial`，原本的通關及後續關卡解鎖可以沿用。Godot 可直接開 `scenes/levels/first_campaign.tscn` 按 F6。

`intro.tres` 管理劇情補給，不保存教學專用價格：

| 欄位 | 用途 |
| --- | --- |
| First Purchase | 第一次採購的塔種與地塊配方，預設哨塔 |
| Second Purchase | 刷新練習保證出現的塔種與配方，預設交叉火力 |
| Supplies | 第一波結束發出的三張施工配方，預設迫擊砲、弩砲、兵營 |
| Guard Cell | 首波兩名臨時護衛的道路格，預設 `(6,2)` |
| Reserve Gold | 兩次採購及一次刷新之外保留的金幣，預設 10 |

`starting_01/02/03.tres` 現在是 `TutorialCardRecipe`，只保存 Tower 與 Tile Preset。它們分別提供哨塔採購、迫擊砲補給、弩砲補給；舊的 Starting Cards／Guided Cells／Upgrade Card 流程已移除。執行時呼叫 `BuildCard.from_parts()`，價格與正式商店一樣讀 `TowerDefinition.card_price`。

第一波後一次補足到 `哨塔價＋交叉火力價＋當次刷新費＋Reserve Gold`；當前為 `30＋50＋2＋10＝92`。已有的擊殺收入與清波獎勵會先扣除，只補差額。完整與略過引導都領相同施工卡，且都只有首波出現兩名臨時護衛。卡片仍由正式購買、入手、放置與撤回交易處理。

修改配方後，請確認兩次採購與三張補給能合法蓋出五座實體塔；第一張必須至少容許兩個朝向，才能完成撤回後的轉向練習。五塔時仍使用正式里程碑快照。修改護衛格時，請確保它位於道路且不在端點或基地保留區。

`events.tres` 是第一關的事件池，引用現有「補給」與「寶石」兩事件。這讓第一場事件集中介紹升級、交換與特殊施工卡；後續關卡仍使用原九事件池。

波次在 Level 的 Acts → Waves 編輯。第 3 波後依序領遺物、放新入口，第 5 波後選事件，第 6 波結算並提供直接下一關。完整流程與調整依據見 [第一關設計](../../../docs/tutorial_campaign.md)，驗收見 [測試說明](../../../tests/tutorial/README.md)。
