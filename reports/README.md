# 歷史量測與整合摘要

[2026-11-30 Chrome／itch.io 試玩版](web_chrome_itch_2026-11-30.md) 記錄下載量、正式戰鬥繪製呼叫、幀時間擷取方式與硬體驗證範圍。

[2026-10-24 main → Routing Sandbox 本地整合](git_integration_2026-10-24.md) 記錄分支／衝突、Phase 5 WIP 保護、此次驗證及未執行項目；原始證據保留在 `.godot/merge-main-2026-10-24/`。

保留有參考價值的結論；各文件只代表記載當時的版本與環境，不是目前版本的通過證據。一次性量測工具及舊版對照程式已清除，不提供已移除工具的重現入口；2026-10-22 的原始樣本與截圖保留在本機 `.godot/test-results/`。

- [2026-10-20 效能摘要](performance_2026-10-20.md)
- [2026-10-22 候選去環](loop_erasure_2026-10-22.md)
- [2026-10-22 批次配額與快照](route_batch_2026-10-22.md)
- [2026-10-22 C++ 候選運算](native_candidates_2026-10-22.md)
- [2026-10-22 P99 調查](p99_investigation_2026-10-22.md)
- [2026-10-22 單執行緒 Web／256 混兵](web_performance_2026-10-22.md)
- [2026-10-23 敵人首次顯示預熱（歷史，分支內舊實作已移除）](enemy_warmup_2026-10-23.md)
- [2026-10-24 流量亮段連續性／Web 量測](road_flow_continuity_2026-10-24.md)
- [2026-10-24 合併 main 後的 Windows／Web／256 混兵](merged_graph_performance_2026-10-24.md)
- [2026-10-23 不透明純色模型共用材質與 Web 對照](shared_material_2026-10-23.md)

- [2026-10-23 三種兵 GPU 動畫與 Web 對照](enemy_gpu_batches_2026-10-23.md)

- [2026-10-23 主選單前共用顯示預熱](startup_warmup_2026-10-23.md)
- [2026-10-23 從主選單進入的 32×32／256 混兵 Web 量測](menu_performance_2026-10-23.md)
- [2026-10-23 載入介面與顯示預熱整合](loading_transition_2026-10-23.md)


功能回歸入口見 [測試說明](../tests/README.md)。後續測試 JSON、截圖與本機 log 放在已忽略的 `.godot/`，需要長期保存的結論才整理成文件。遊戲數值以目前 Resource、場景與程式為準。
