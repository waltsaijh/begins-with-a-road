# 大老鼠群 large_rats

以 Blender 5.2.3 內建 glTF 匯出器製作。從專案根執行
`blender -b --factory-startup -P tools/assets/blender/large_rats/build.py`。
腳本讀取 assets/models/enemies/art_g/rats.glb，寫出本目錄 model.blend 與同一 art_g 目錄的 large_rats.glb。固定幾何，無隨機數。GLB 採 Y up、active vertex color、無動作剪輯。
Godot 4.7.2 匯入後執行
`godot --headless --script res://tools/assets/build_enemy_art_g.gd -- --only=large_rats`
產生 art_g/large_rats.tscn 及網格。兵種在 assets/data/troops/large_rats.tres。

以足底為原點，Blender +Y 朝前，Godot −Z 朝前。含尾巴的 Godot 靜止 AABB 起點 (-0.115, -0.000228, -0.284394)，尺寸 (0.23, 0.290228, 0.96946)，遊戲另乘 1.05。沿用四足與尾根樞軸和鼠群 gallop。四片鋼甲併入 Body，鋼、銅、亮邊和內襯的線性色值見 build.py。無建築占格、升級或額外插槽。

Godot 共 6 網格、6 表面、1 種共用 solid_color 材質，1926 頂點、2916 三角形。已檢查正交近景與三隻同場的尺寸對照，未測完整關卡多角度遠景、Web 或平衡。
