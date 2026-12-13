# 《Begins With a Road》展場版驗收

2026-12-13，繁體中文，16:9，單檔循環。交付路徑為 build/trailer。完整鏡位、進出格、字幕、音效提示、備選剪點與驗收條件見 edit/timeline.csv，拍攝命令和各段格式見 review/takes.json。重製說明見 README.md。

## 成片

|檢查|結果|證據|
|---|---|---|
|影音格式|PASS|final/Trailer.mp4，60.000 秒，3,600 格，1920×1080，60/1 fps，H.264 yuv420p BT.709，AAC 48 kHz 雙聲道，112,387,582 bytes，平均約 14.99 Mbps，moov 在 mdat 之前。詳見 review/ffprobe.json|
|解碼及音量|PASS|FFmpeg -xerror 完整解碼影像與聲音，整合 −16.09 LUFS，真峰值 −1.62 dBTP，LRA 5.70 LU。review/checks.json、loudness.json|
|連續性|PASS|掃描 3,600 格 192×108 灰階代理，平均亮度小於 5 的黑格為 0，相鄰格平均差小於 0.055 且持續至少 15 格的區間為 0。此項只偵測近乎靜止的段落|
|畫面抽驗|PASS|逐段檢查原始試拍、字幕鏡頭、切點前後與落塔、轉彎、射擊、巨獸特寫連續幀。review/contact.jpg、cuts.jpg、motion.jpg、third.jpg、thumbnail.jpg。53.83–54.17 秒為設計的白色轉場|
|字型|PASS|edit/encode.log 選用 NotoSansTC-Medium 與 Georgia，無缺字警告。畫面已燒入繁中，CTA 54.72–58.56 秒，字幕另存 ASS 及 SRT|
|循環檔案|PASS|尾格為 home 第 529 格，首格為第 530 格。FFmpeg 循環取樣接點前後各 12 格並聽取接點聲音，見 review/wrap.jpg 與 wrap.wav。接點灰階平均差 2.95，鄰格約 2.32–2.42|
|實體驗收|NOT RUN|未在展場播放器、實際螢幕距離或音響上驗證。未進行陌生玩家靜音理解測試。人工檢視採影格與音訊抽樣，技術解碼覆蓋全長|

SHA-256 為 `0158ee4f876bd06f61f7d601ea0111a15d86a2d42ec82941764deed2ced9fc67`。

## 實機與取捨

- 拍攝來源為 experiment/routing-sandbox 的 708b965a54ba2f2b21326bb273bb607bd1eeedba，加上工作樹原有的 assets/data/levels/frontier.tres。拍攝副本與目前檔案 SHA-256 都是 a9c9c36b50159fc9e691214334008f43c46fcb44e332b79798ab884e179c6dca。開工前另有未追蹤的 .agents/skills/game-trailer-director/。兩者原樣保留，沒有提交或推送。
- Godot 4.7.2 stable，OpenGL Compatibility，RTX 4060 Laptop，Movie Maker 固定 60 fps。初次 45 格試錄受專案視窗設定影響為 1280×800，因此在副本單獨設置解析度。八段原始檔均經 ffprobe 驗證為 1080p60 MJPEG 加 PCM 48 kHz，含一次備用巨獸鏡頭，共 1,163,753,902 bytes。OBS 在 PATH 與檢查的標準安裝位置未找到。FFmpeg／ffprobe 9.1，Python 3.14，NumPy 2.5.5。
- 畫面來自 scenes/level.tscn 與 scenes/levels/first_campaign.tscn。種子 23，依遊戲的 balance-seed 規則做牌組、出兵與遺物初始化。鏡頭有意改變仰角、焦點與縮放，多數隱藏 HUD。使用遊戲現有卡牌，在準備期以 select_card、rotate_card、validate_card、place_selected 提交。預覽格與選牌由腳本指定，保留正式視覺與動畫。沒有模擬滑鼠拖曳或戰鬥中建塔。
- 0–23.5 秒以同一個塔位連接出牌和第一、二波。home 的第 612 格預覽、第 681 格落塔，成片分別為 1.37 與 2.52 秒。road 第 1180 格騎兵出營，第 1320 格已進入轉角。charge 第 540 格可見敵人在 z = −0.5 的新路上。第 620–849 格透過遊戲時間縮放至 0.55 倍，原生繪製每一格。
- 23.5–27.5 秒插入教學關首波，採略過教學對話的正式模式。使用遊戲發放的射擊，dawn.log 第 586 格命中範圍含 5 隻鼠，保留正式手牌和瞄準環。
- 27.5–54 秒回到第二關，讀取現行 5 ACT 共 13 波，跳至第 4、9 波結束後的入口階段，選用正式演算產生的 (11,−8) 與 (16,8)，再分別拍攝第 11、13 波。只跳過中間戰局、抽牌和經濟流程，沒有自行增加敵軍或改動傷害、路徑與勝敗。後期以正式 2 倍戰速拍攝，巨獸登場前恢復 1 倍。siegeB 第 923 格實際生成 ravager，第 1010 格解除自動回拉以接續特寫。未展示結局。以上屬預設情境剪輯，無法據此推論單局進度、遊戲難度或展場玩家一定能走到末波。
- 分鏡省去商店、事件和遺物頁，讓路線成長佔主要篇幅。片尾英文字標為後製排版。沒有外部遊戲素材、預渲染假戰鬥或生成式遊戲畫面。

## 隔離與回歸

- PASS，git check-ignore -v 指向 .gitignore 第 8 行 /build/。tools/trailer/.gdignore 與 build/trailer/.gdignore 阻止 Godot 掃描，現有 Web preset 另排除 tools/*、build/*。正式遊戲無腳本接線。拍攝使用獨立的 APPDATA，紀錄在 profile。未重新匯出發行包。
- PASS，正式主場景以圖形模式啟動 235 次迭代，見 review/startup.log。未人工操作選單。headless 的 card_drag_placement、boss_arrival、act_spawn_expansion（475 項）、road_flow_preview、tile_animation、tutorial/intro（131 項）通過。首次 intro 設有 7,000 次迭代的上限，未產生結論，改用固定 60 fps 重跑取得 CAMPAIGN_RESULT，見 review/test_tutorial.log。
- 限制，Godot 關閉時報告 ObjectDB 與仍在使用的資源，原主場景、部分測試與拍攝副本均有記錄。未修改遊戲清理流程。所選 AVI 都已正常結尾，成片完整解碼，無拍攝腳本錯誤。未跑完整測試套件或實機展場壓力測試。

## 素材與權利紀錄

- 原創配樂由 score.py 以 NumPy 合成撥弦、木管、弦樂、軍鼓、定音鼓及低音銅管，120 BPM，未引用外部錄音、曲庫或遊戲 BGM。現場聲為 Movie Maker 擷取的遊戲音軌，BGM bus 靜音。game.wav 保留落磚、開波號角、塔攻擊、法術與巨獸等音效，score.wav 是獨立配樂。mix.wav 為動態配平與兩階段正規化結果。
- 美術、UI、關卡及音效沿用使用者提供的本地遊戲。未找到可逐一證明所有原有音效可公開展映的授權清單，公開播映前仍應由權利人確認。未額外下載第三方素材。
- 中文字幕使用專案 Noto Sans TC Medium，SIL OFL 1.1 見 assets/fonts/OFL.txt。英文使用本機 Windows Georgia 商用系統字型進行影片排版，未附 Georgia 字型檔。另機重製需同字型或重新確認排版。

