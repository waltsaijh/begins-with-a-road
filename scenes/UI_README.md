# 遊戲 UI 場景索引

固定介面由場景中的節點編輯；數量依資料改變的卡牌、ACT、波次標記及地塊格子，執行時複用／實例化對應的場景範本。程式處理選取、資料、計時、布局與動畫，不再以 `Control.new()` 建立遊戲介面。共用範本集中在各分類自己的 `components/`，整體介面場景維持在分類根目錄。

| 要調整的內容 | 場景 | 編輯位置 |
| --- | --- | --- |
| 第一關副官指引 | `tutorial/tutorial_overlay.tscn` | 頂列下方單側線提示與動態焦點框；模式、繼續、轉向／重播及準備期重看按鈕由 TutorialDialogue 呈現；首次法術、六塔示範與正式交易由 Director 編排；暫停、載入及結算隱藏 |
| 頂部金幣、倍速、暫停與暫停選單 | `levels/level_hud.tscn` | `Header`、`PauseBlocker/Menu`；按下即暫停模擬；根節點 `pause_seconds` 僅控制 0.35 秒手牌與商店收合，`pause_menu_fade_seconds` 控制 0.35 秒淡入淡出；文字選單樣式位於 `assets/themes/pause_controls.tres` |
| 暫停選單項目 | `levels/components/pause_menu_item.tscn` | 固定根 Control 與子 Button；Button 的 Hover Shift／Hover Seconds 控制左移距離與 ease-in-out 時長，hover 文字變黑但不縮放；各選項文字與動作由 LevelHUD 指派 |
| 主畫面／選圖／遊戲切換 | `interface/screen_transition.tscn` | 根節點 Duration 預設 0.5 實際秒；`WhiteVeil` 全畫面變白後切換，再淡出；過渡期間攔截輸入 |
| 世界提示的共用對話框外觀 | `interface/components/speech_bubble_frame.tscn` | `Background` 的淡色底、`Border` 的青灰邊框；Frame Size／Tail Height 控制框體與置中尖角，開波與塔 hover 共用 |
| 防禦塔 hover 與升級回饋 | `towers/components/tower_hover.tscn` | 根 CanvasLayer 7 高於開波提示的 Layer 6；`TowerHover/Margin/Content/TowerName` 靠左、`Level` 靠右；Text Theme 與開波標題統一為 16px 青灰色細字、無描邊，Content 的 Separation 為 12px，框寬依內容貼合 |
| 開波提示 | `levels/components/start_wave_callout.tscn` | 固定40×44 Button、只顯示透明底的 Title 驚嘆號，字形繞中心鐘擺；Hover 的 Popup 與 NextWaveIntel/Scroll/Items 使用 troop_intel_item.tscn 的兵種名稱×數量文字直列 |
| 已持有遺物圖示 | `relics/relic_choice.tscn` | RelicBar/Scroll/Items 依持有種類建立按鈕與疊加數字，Toggle 可收合為圖示＋總件數；窄視窗在下方展開原圖示列，點擊開 Collection 詳情。獨立 `relic_inventory.tscn` 保留供工具使用 |
| ACT 遺物三選一 | `relics/relic_choice.tscn` | Modal/Backdrop 全畫面變暗，Blocker 獨立保留頂部 80px 點擊；Center/Layout 置中三張 184×272px、間距 20px 的卡牌，單卡使用 `relics/components/relic_card.tscn`；保留 Collection 詳情，與圖鑑共用 HUD 暫停擁有權 |
| 特殊事件桌遊牌 | `events/special_event_choice.tscn` | Root/Shade 保留戰場輪廓；Scroll/Panel 容納標題與卡牌列，單卡使用 `events/components/event_option_card.tscn`。卡面獨立於固定 Button 命中區，既有選塔提示仍在 Root/TargetHint |
| 直接放置新入口 | `levels/spawn_expansion.tscn` | 根節點 Search Depth／Frontier Band；依 Level／ACT 原時機分類四區並只排除上次區域，一次顯示候選格／Hover路徑與入口預覽，玩家直接點擊落點才建路，沒有方位按鈕 |
| 新入口模型 | `levels/components/expansion_start.tscn` | `Visual` 的起點模型；邏輯根節點固定，只有模型跟地塊浮起 |
| 時間線整體 | `levels/wave_timeline.tscn` | 根節點的 Preview／Appearance；`Progress` 用 `clip_contents` 水平裁切填色 |
| 時間線軌道 | `levels/components/wave_timeline_track.tscn` | `Line` 的線寬與高度、`StartDivider` |
| 波次圓點與 ACT 分隔線 | `levels/components/wave_timeline_marker.tscn` | `Dot/Fill`、`Dot/Outline`、`Divider` |
| ACT 文字 | `levels/components/wave_timeline_act.tscn` | Label 的高度、對齊；目前 ACT 的字型與整體字級／顏色由時間線根節點指定 |
| 放置旋轉提示 | `cards/components/rotation_key_hint.tscn` | `Key` 底框、`Key/Letter`、`ClockwiseArrow/Curve`、`Head`；根節點可調 0.5 秒停留、淡入時間與浮起距離 |
| 手牌容器 | `cards/card_hand.tscn` | `Cards`；根節點 `vertical_offset` 調整手牌高度，平行排列由 CardHand 計算，沿用 CardFanLayout 間距及命中；暫停時手牌與商店隨 LevelHUD 的 `pause_seconds` 滑出，白色遮罩由 `levels/level_hud.tscn` 的 `PauseBlocker/WhiteVeil` 調整 |
| 正面卡牌 | `cards/components/card_view.tscn` | 背景、外框、捷徑、塔圖示、標題、價格與地塊圖容器 |
| 卡名、價格、牌背 | `cards/components/card_title.tscn`、`cards/components/card_price.tscn`、`cards/components/card_back.tscn` | 各子節點 |
| 地塊圖的一格 | `cards/components/card_diagram_cell.tscn` | 根 ColorRect 是道路顏色；`Tower` 是塔格顏色，`Tower/Accent` 是塔色圓點 |
| 商店與商品槽位 | `cards/card_shop_view.tscn`、`cards/components/shop_slot.tscn` | 點基地開啟，`Root/Slots` 為商品槽位；根節點 `fan_angle`／`edge_margin` 調整商店小弧與貼角留白，關閉時 Root 隱藏。HAND外觀讀deployment SVG，SHOP沿用原圖 |
| 獨立測試地圖的開始按鈕 | `enemies/components/enemy_wave_controls.tscn` | `Root/Start`；正式關卡使用起點對話框 |
| 新敵人情報視窗 | `enemies/components/enemy_intelligence_detail.tscn` | `Panel` 紙色底、Header、共用圖鑑 Preview、可捲動文字、Footer 切頁；只顯示本批新敵人 |
| 敵人護盾、技能條與狀態圖示 | `enemies/components/enemy_status_appearance.tscn` | Background／Shield、Skill、Icon 外觀仍由單一範本管理；不再提交 Health 或其他頭頂生命值條 |
| 敵人狀態顯示層 | `enemies/components/enemy_status_overlay.tscn` | `EnemyStatusOverlay` 的 `icon_gap`；`Appearance` 是外觀範本，遊戲中會隱藏 |
| F1 vertex 標記 | `navigation/components/vertex_marker.tscn` | Point 的圓點與 ID 的字級／外框／高度；F1 同時顯示目前圖的 vertex 與編號 |
| F1／F2 除錯面板 | `navigation/route_debug_panel.tscn` | 按鈕、圖例、地塊資訊與錯誤訊息 |

敵人狀態由同一個 overlay 的單一 MultiMeshInstance2D 繪製，每批只保留一份外觀範本，不為每隻敵人建立整組 Control。啟動時讀取上表列出的尺寸、顏色與樣式：矩形 StyleBoxFlat 由 shader 繪製，圓角、陰影及其他樣式一次烘焙到共用圖集；靜態效果圖片首次使用時加入圖集，敵人清空後釋放圖示快取。執行期間修改範本需重新建立顯示層；任意新增的節點不會自動繪製到每隻敵人頭頂。`Health`／`Shield` 在範本中的寬度只用來展示外觀，遊戲中的比例由血量與護盾決定。

節點名稱是程式讀取資料的介面，調整位置、尺寸、樣式與素材即可；如要重新命名節點，也需更新對應腳本路徑。動態集合請編輯其 `.tscn` 範本，而不是執行中的 Remote 複本。場景內顏色若由資料覆寫（塔 accent、目前 ACT、時間線進度），可在其根節點的 Inspector 調整相關設定。

設定頁面：`scenes/settings/settings_page.tscn`（分類、可捲動 key/value 選項與右側捲軸），共用列為 `scenes/settings/components/setting_row.tscn`，樣式為 `assets/themes/settings.tres`。以 Control 與暫停選單共用主畫布，透明根節點攔截背景輸入；返回／Esc 保持暫停。
設定頁面內的分類／返回／選項共用 `scenes/settings/components/settings_button.tscn`，Focus Seconds 控制底線漸展；背景透明，白色遮罩強度由 LevelHUD 的 Settings Veil Alpha 控制。
SettingsButton 的 hover 僅將文字變黑，維持 Light 字重、原尺寸與命中範圍，不縮放；checkbox 現為無圖示文字開關，底線表示選中值。語言切換沿用原控制項，保留底線動畫。

開始選單：`scenes/menus/main_menu.tscn`。Interface/Home/Column 保存徽記、標題、說明及三個明確按鈕；Interface/Entry 調整淡入動畫，SettingsVeil／SettingsPage 與主畫布的設定頁共用宿主流程。`menus/components/menu_stage.tscn` 保存固定道路、柱子、端點、燈光、透視相機及雲材質，Entry 控制橋面浮起。`menus/components/menu_crest.tscn` 使用明確的 Line2D／Polygon2D 節點，沒有程式繪製或執行時生成。以上場景可直接在編輯器修改。
選圖頁：`scenes/menus/map_selection.tscn` 的 Heading 與 Footer/Column 保存固定介面，Footer 可調名稱、索引、描述、關卡規模及按鈕排版，Entry 控制淡入。按下一步只在 Footer/Column/Details 的固定 104px 高區域內，把 Info 換成 RunOptions 的兩欄、兩排選項區（左上難度、右上起始手牌、左下額外事件、右下提示），RunOptions 的 Separation 調整欄間留白（64px），各欄 Group 的 Separation 調整排間留白（24px），Details/Divider 為中央 1px 淡青垂直線，僅在選項步驟顯示，最後按開始作戰；Heading/Step、地圖名稱／箭頭與相機保持原樣，Actions 的按鈕由場景保存固定位置及尺寸，不隨文案長度移動。LeftColumn／RightColumn 以 CenterContainer 置中整欄 Group，Group 內各列與 Hint 均左對齊，同欄 Key 依語言共用寬度；OptionLabelPadding 保留左側透明內距；CompactOption 調整選項字級／留白，Underline Inset 控制底線與底緣距離。選項為流程原型，尚不影響戰局。`scenes/menus/components/map_preview.tscn` 保存共用預覽宿主與 Camera3D，選中地圖時由 Level.terrain 延遲載入地形，換圖釋放舊副本；預覽根節點的 Top Clearance／Bottom Clearance／Horizontal Fraction 調整標題與下方操作的取景留白，Zoom 控制視覺倍率（目前 1.0，Bottom Clearance 為 280px）；Camera3D 保留 45° 俯角，Z 較長地圖轉向 -90°。解鎖狀態使用原 Info 區顯示未解鎖／未完成前置，不另建對話框。自動發現、前置 ID 與通關保存見 `assets/data/levels/README.md`。

一般商店 Root/Slots 為單排 Offer0–3 加右端 Reroll，保留牌背與動畫；輔助池 API 與資源供工具使用，不在一般商店販售。岔路 ↑／↓ 外觀範本位於 `traffic/components/traffic_delta_overlay.tscn`，只比較候選與基準實際配額，不代表行進方向。

`progress/progress_page.tscn` 繼承 `settings/settings_page.tscn`，由主畫面與暫停選單開啟，以分類／條目／詳情三欄列出防禦塔、敵軍與遺物，詳情的旋轉模型在 `progress/components/model_preview.tscn`介紹；條目範本為 `progress/components/progress_entry.tscn`。
