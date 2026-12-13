# 破陣兵 Breaker

參考玩家提供的野蠻人多視角圖和精銳士兵、精銳重裝兵。放大肩背、髮辮和雙刃斧，保留暖色皮膚、紅腰布、金屬護腕及毛皮靴口。使用平面法線與頂點色，沿用 Art G 的色調與 solid_color 材質。

## 重建

1. 在 Blender 5.2 的 Python Console 或 Blender MCP 執行 `import runpy; runpy.run_path(r"D:/games/begins-with-a-road-routing/tools/assets/blender/breaker/build.py", run_name="__main__")`，其他工作區請改成對應的絕對路徑。腳本在暫時場景產生同目錄的 model.blend 和 assets/models/enemies/elite/breaker.glb，完成後切回原本場景。
2. 在專案根目錄用 Godot 4.7.2 執行 `godot --headless --import` 和 `godot --headless -s res://tools/assets/build_breaker.gd`，重建 breaker_*.res。遊戲使用 breaker.tscn，圖示為 assets/sprites/enemies/breaker.png。改動支點時同步更新場景位置。圖示須另外渲染。

## 模型和動作

腳底原點，Blender +Y 朝前、Z 朝上，Godot −Z 朝前。頭頂約 1.25 單位。Body、Arm1、Arm-1、Leg1、Leg-1 共 2740 三角面。Godot 肩點 (±0.309, 0.797, 0)，髖點 (±0.123, 0.347, 0)。巨斧隨 Arm-1 動作，步行沿用 miniature_enemy，蓄力與劈下由 breaker_model 控制。

Godot 桌面版已對照兩個精銳兵種並檢查行走、蓄力、劈下、復位、圖示和旋轉預覽。280×240 與 160×240 各取 36 個角度，透明邊界均完整。未測 Web。
