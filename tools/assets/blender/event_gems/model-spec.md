# 特殊事件寶石

用 Blender 執行同目錄的 `build.py` 可重建 `model.blend` 與 `assets/models/events/` 的兩個 GLB。來源場景把碎片移到右側方便檢視，匯出時兩款均使用正式卡牌的格心錨點。

| 模型 | 占格及輪廓 | 三角形 | Mesh／材質 |
| --- | --- | ---: | ---: |
| large_gem | 2×2，單枚青綠八角切割寶石與四爪金屬托架，晶體中心位於 Godot 局部 XZ (0.5, 0.5) | 296 | 1／6 |
| small_gem | 1×1，三枚藍紫色五角斷晶，高度約 0.79、0.50、0.29 格 | 78 | 1／3 |

兩種事件卡的 `model` 欄位直接引用 GLB。放置預覽與棋盤實例共用 `SpecialCardDefinition.create_visual()`。
