# 攻城巨獸重踏

在 Blender 的 Object Mode 透過 MCP 執行 `runpy.run_path`，傳入本目錄 `stomp.py` 的絕對路徑及 `run_name="__main__"`。腳本以隔離場景匯入 `assets/models/enemies/art_g/ravager.glb`，保存可編輯的 `stomp.blend` 和 Godot 使用的 `ravager_stomp.tres`。此動作沿用原有七個部件，沒有新增模型、材質或變更道路占格。Blender +Y 對應 Godot −Z。

30 fps，第 0 至 30 幀由近戰計時驅動，第 23 幀起揚至 51 度，第 30 幀接地，第 39 幀回正。以兩側後腿根部的中點為支點，前腿、頭部和尾部跟隨軀幹，前腿另有不對稱收折。Godot 的 `ravager_stomp.tscn` 由 `ravager_model.gd` 手動取樣，在步行姿勢更新後套用。受暈眩時暫停起揚。落地由戰鬥邏輯發出 `stomped`，同一擊在前腳位置放出一次性沙塵，後續回彈不依賴攔截者存活。

驗證場景為 `tests/enemies/boss_stomp.tscn`。可加使用者參數 `--capture-stomp` 在有畫面的 Godot 中擷取連續影格，輸出至 `.godot/test-results/enemies/stomp/`。登場與吼叫另由 `tests/enemies/boss_arrival.tscn` 驗證。
