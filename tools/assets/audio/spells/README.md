# 法術音效來源

`shooting.mp3`、`thunderbolt.mp3`、`cannon.mp3` 是使用者提供的 `spell_shooting_sfx.mp3`、`spell_thunderbolt_sfx.mp3`、`spell_cannon-shot_sfx.mp3` 原檔副本。來源目錄不匯入遊戲；Web preset 亦排除 tools。

在專案根目錄執行 `godot --headless --path . --script tools/assets/build_spell_audio.gd`，再重新匯入專案，產生 `assets/audio/spells/` 的單聲道 PCM16 WAV。輸出取樣率使用 AudioServer mix rate（本次 44100 Hz）。

- 射擊：取來源 0.96–1.34 秒，以 0／35／70 ms 延遲與 1／0.65／0.4 權重疊成齊射，再乘 0.56；長度 0.45 秒。
- 閃電：取來源 0.11–1.02 秒，振幅乘 0.65；長度 0.91 秒。
- 重砲：取來源 0.065–1.60 秒，振幅乘 0.72；長度約 1.535 秒，峰值約 0.471。砲彈抵達時播放一次。
- 三者剪輯均有 4 ms 淡入、60 ms 淡出；不正規化、不循環。遊戲內另以 -8 dB 播放，走 Combat 匯流排，共用四個專屬法術聲道，超額取代最舊一聲。

其他攻擊聲由相同來源衍生，不增加外部素材：support 使用單段射擊 1.25 倍速、增益 0.65；volley 使用原齊射 0.93 倍速、增益 0.65，再疊 85 ms／0.32 倍回聲；snipe 使用單段射擊 1.5 倍速、增益 0.85；double 使用已減益的 cannon 0.95 倍速、增益 0.72；delayed 使用 cannon 0.82 倍速、增益 0.95，再疊 100 ms／0.32 倍回聲。變速採線性重取樣，音高與長度一起改變。

bind／fortify／rally／reinforce／last／charge 由同一建置工具以正弦諧波、固定種子濾波噪聲與包絡離線合成，分別是下降顫音、護盾和弦、上行集結音、雙拍召援、低頻衝擊、短蓄力音。無執行期合成或循環播放。

2026-11-29 本次建置與法術回歸通過；14 個 WAV 均為單聲道 44100 Hz，峰值介於約 0.152–0.529，無 PCM 截波。實際戰鬥混音聽感仍需在遊戲內驗收。
