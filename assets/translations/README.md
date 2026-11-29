# 翻譯 key 規則

使用點號分隔命名空間，每段都是小寫 snake_case。key 是穩定識別碼，不是顯示文案；修改中英文名稱時只改 CSV 內容，不改 key。

| 用途 | 範例 |
| --- | --- |
| 兵種名 | `troop.soldier.name`、`troop.heavy.name` |
| 塔名 | `tower.sentry.name`、`tower.crossfire.name` |
| 地塊前綴 | `tile_preset.corner`、`tile_preset.blasting` |
| 暫停選單 | `ui.pause.resume`、`ui.pause.exit` |
| 卡名組合格式 | `card.name_format` |
| 未設定卡片 | `card.unassigned` |

Troop 與 TowerDefinition 的 **Name Key** 與 TilePreset 的 **Prefix Key** 填入上述識別碼。實際英文、繁體中文放在 `card_names.csv` 的 `en`／`zh_TW` 欄。例如新增兩個字的地塊 ID 可以使用 `tile_preset.corner_bridge`。

`card.name_format` 的英文值為 `{prefix} {tower}`，中文值為 `{prefix}{tower}`；請保留格式中的兩個 placeholder。卡面本身使用獨立的前綴／塔名節點，套用對應字重與行數。

編輯 CSV 後讓 Godot 重新匯入；產生的 `.translation` 已登錄在專案設定。切換語言使用 `TranslationServer.set_locale("en")` 或 `TranslationServer.set_locale("zh_TW")`。新增 key 時也應補齊兩種語言，避免畫面直接顯示識別碼。

遺物的 `relic.<id>.description` 使用簡短、直覺且略帶個性的效果提示，中英文維持相同意思；不羅列完整倍率、疊加上限或行程／索敵等內部規則。詳細機制與數值以 RelicDefinition 參數及 `docs/phase3.md` 為準。

## 玩家可見文字的範圍（2026-11-27 盤點）

遊戲執行時玩家看得到的文字一律用 key 放在本表、並補齊 `en`／`zh_TW`；場景裡的 Label／Button 預設文字也寫 key（Control 會自動翻譯），不寫中文或英文原文，即使執行時會被程式覆寫。

- ACT 名稱：ActDefinition.title 存 `ui.act.N`（目前 1～8，中英皆為 ACT I～VIII），時間軸以 `tr()` 顯示；也可填自由文字，`tr()` 找不到 key 時原樣顯示。波次編輯器新增 ACT 時預設用 `ui.act.N`。
- 升級失敗提示（拿同種塔牌指向已建塔時，卡牌預覽塔頂顯示的紅字）：`tower.upgrade.*`。
- F1／F2 除錯面板的按鈕、說明與地塊資訊：`ui.debug.*`（threat 等欄位名刻意保留英文）。

刻意不放進本表的文字：只給開發者看的設定錯誤／驗證訊息（Resource 的 configuration_error、地形端點與石柱錯誤、建造驗證失敗原因等，正式遊戲只出現在 F1 面板或 log）、編輯器工具與試驗場（addons、塔牌編輯器、Construction 原型、tests）、語言選單的「繁體中文／English」（語言名稱慣例以各自原文顯示），以及兵種 Resource 的 `ability_text` 舊備援文字（正式畫面讀 `enemy.intelligence.*`）。`text.enemy_codex_text.6` 兩語都是一個空白，是刻意的分隔字元。

