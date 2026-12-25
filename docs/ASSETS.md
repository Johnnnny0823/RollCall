# 素材清單與授權

更新：2026-12-25，版本 0.2.1。遊戲沒有使用其他遊戲的素材，也沒有使用現成歌曲。

| 類別 | 檔案 | 來源 | 授權 |
|---|---|---|---|
| 場景、人物、道具、介面圖 | `game/assets/art/*`、`game/data/map.json`、`props.json`、`anims.json`、`extras.json` | 本專案的 `tools/art/*.py` 逐像素繪製 | 專案自有 |
| 音效、環境聲、歌曲 | `game/assets/audio/*`、`game/data/audio.json` | 本專案的 `tools/audio/*.py` 以數學合成。沒有錄音，也沒有取樣 | 專案自有 |
| 像素字型 Cubic 11 1.451 | `game/assets/fonts/Cubic11.ttf` | ACh 等人 | 字型內附授權，全文見 `docs/licenses/Cubic11.txt` |
| 手寫字型 Iansui 1.012 | `game/assets/fonts/Iansui-Regular.ttf` | The Iansui Project Authors | SIL OFL 1.1，見 `docs/licenses/Iansui-OFL.txt` |
| 引擎 Godot 4.8 | 執行檔 | Godot Engine contributors | MIT，匯出時附上 `Godot-license.txt` |

## AI 使用

- 程式、對白、關卡、繪圖腳本和聲音腳本由 Claude（Anthropic 的 AI）撰寫，依使用者的企劃與試玩意見製作。
- 沒有使用圖像生成模型、語音合成服務或音樂生成服務。人物聲音是合成的短音，不是人聲。
- 日後上架時，各商店對 AI 內容的揭露規定要另外查證。

## 重新產生

```
python tools/art/extras.py
python tools/audio/build.py
```
