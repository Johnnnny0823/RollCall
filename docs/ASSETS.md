# 素材清單與授權

更新：2026-12-28，版本 0.6.0。遊戲沒有使用其他遊戲的素材，也沒有使用現成歌曲。

| 類別 | 檔案 | 來源 | 授權 |
|---|---|---|---|
| 場景、人物、道具、介面圖 | `game/assets/art/*`、`game/data/map.json`、`props.json`、`place.json`、`anims.json`、`portraits.json`、`extras.json` | 本專案的 `tools/art/*.py` 逐像素繪製 | 專案自有 |
| 音效、環境聲、歌曲 | `game/assets/audio/*`、`game/data/audio.json` | 本專案的 `tools/audio/*.py` 以數學合成。沒有錄音，也沒有取樣 | 專案自有 |
| 像素字型 Cubic 11 1.451 | `game/assets/fonts/Cubic11.ttf` | ACh 等人 | 字型內附授權，全文見 `docs/licenses/Cubic11.txt` |
| 手寫字型 Iansui 1.012 | `game/assets/fonts/Iansui-Regular.ttf` | The Iansui Project Authors | SIL OFL 1.1，見 `docs/licenses/Iansui-OFL.txt` |
| 引擎 Godot 4.8 | 執行檔 | Godot Engine contributors | MIT，匯出時附上 `Godot-license.txt` |

## 0.5 新增的圖

全部由本專案的 `tools/art/*.py` 繪製，沒有下載任何素材。

| 內容 | 檔案（`game/assets/art/`） | 繪製腳本（`tools/art/`） |
|---|---|---|
| 宿舍洛克齋與周邊的地圖、光影、室內物件 | `ground.png`、`sun_day.png`、`sun_dawn.png`、`wet.png`、`place.png` | `dormdef.py`、`dormdress.py`、`dormlives.py`、`place_dorm.py` 與原有的校園腳本 |
| 揚塵家 | `char_yang.png` | `chars.py` |
| 宿舍與校慶的人物、日常動作 | `crowd_c18.png` 到 `crowd_c29.png`、有名字的 `crowd_*.png`、`sick_believer.png`、`sick_jiahao.png`、`sick_manga.png` | `people_faces.py`、`people_friends.py`、`people_life.py`、`people_students.py` |
| 新人物的頭像 | `portraits.png` | `portraits_cast.py`、`portraits_plate.py` |

原有的部分角色與路人圖表也重新畫過。`dorm_look.py` 和 `people_check.py` 是檢查用腳本。

## 0.6 新增的圖與聲音

同樣全部由本專案的腳本產生，沒有下載任何素材，也沒有用圖像或聲音的生成模型。

| 內容 | 檔案 | 腳本 |
|---|---|---|
| 運動會的選手、7 號、啦啦隊，以及他們之後的樣子 | `crowd_c30.png`、`crowd_c31.png`、`crowd_seven.png`、`crowd_cheer.png`、`sick_c30.png`、`sick_c31.png`、`sick_seven.png`、`sick_cheer.png` | `people_sheets.py` 與 `people_*.py` |
| 棕熊（平常、耳朵紅的時候）與頭像 | `crowd_net_head.png`、`crowd_net_red.png`、`portraits.png` | `people_sheets.py`、`portraits.py` |
| 音響、擴音筒、閃光紙、漫畫通的筆記本 | `extra.png` | `extras_items.py`、`extras.py` |
| 跑道、接力棒、號碼布、攤位、伺服器室的燈 | `place.png` 與校園地圖 | `campuspaint.py`、`place.py` |
| 比賽、攤位、伺服器風扇、別校的訊息、鍋子當鼓、撐門 | `game/assets/audio/` | `tools/audio/club.py` |

## AI 使用

- 程式、對白、關卡、繪圖腳本和聲音腳本由 Claude（Anthropic 的 AI）撰寫，依使用者的企劃與試玩意見製作。
- 沒有使用圖像生成模型、語音合成服務或音樂生成服務。人物聲音（包括尖叫和對話時的短音）都是合成的，不是人聲錄音。
- 校園的配置只在大方向上參考一所大學校園的公開平面圖（筆直的主幹道、圖書館在盡頭、旁邊有水池），沒有描圖，也沒有使用該校的名稱或標誌。
- 《Dread Dawn》等作品只看過商店頁、影片與討論串，用來了解氣氛和玩家的抱怨，沒有取用任何素材。
- 日後上架時，各商店對 AI 內容的揭露規定要另外查證。

## 重新產生

```
python tools/art/campuspaint.py      （校園地圖，會先跑 campusdef 與 campusdress，含宿舍）
python tools/art/place.py            （大校園的道具）
python tools/art/chars.py            （人物）
python tools/art/portraits.py        （頭像）
python tools/art/extras.py           （物品與介面圖）
python tools/audio/build.py          （全部聲音）
```
