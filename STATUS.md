# 《明天還要點名》STATUS

更新：2026-12-25。里程碑：M0 開發中，**整局可從下午玩到隔天清晨，但尚未交付**（未匯出、未完成獨立驗收、未經真人試玩）。

## 怎麼啟動

- 雙擊 `PLAY.cmd`。需要 `D:\AI-Workspace\tools\godot\4.8\Godot_v4.8-stable_win64.exe`；每次啟動會先匯入素材。
- 尚無獨立的 Windows 執行檔。
- 按鍵：WASD 移動、Shift 跑、Ctrl 潛行、E 互動（按住推拉）、左鍵推開、右鍵丟罐、Q 呼叫同伴、Space 遙控音箱、滾輪音量、R 轉桌、F 換目標、G 放下、Tab 點名簿、T 按住快轉（只在安全時段）、F5 快存、F3 開發疊圖、Esc 暫停。可在設定改鍵。
- 讀檔：暫停或標題頁的「讀檔」。`crisis` 為警報時自動存、`dawn` 為清晨自動存、`quick` 為 F5；開新局時上一局的三份會移到 `last_*`。

## 已實作

- 模擬核心（`game/src/sim`，固定 60 Hz、同種子可重現）：移動、推音箱／推車／折桌、門與門閂、聲音傳播、感染者視聽與追蹤、三位同伴、電池、下午三選二、停電、守夜、點名、早餐、隔天目標。
- 主程式 `game/src/main.gd`、存檔（背景寫入、校驗、備份）、設定與改鍵、畫面、介面與選單、音效引擎。
- 美術與聲音皆由 `tools/art`、`tools/audio` 的腳本產生。

## 測試結果（2026-12-25）

真實按鍵與滑鼠事件，跑正式主場景，過程不改世界狀態：

- 整局 `a_all_home` 種子 1：全員到齊並完成清晨目標。
- 驗收案例 16 項最後一次執行皆通過（`python tools/dev/cases.py`）：推音箱途中、推車載人途中、停歌後、清晨早餐後的存讀；快速重玩不動舊存檔；倒下重試；暫停與失焦；改鍵；單按切換；推車卡門；桌子封門；丟撿物品；沒電；空手過夜；同伴落單；快轉。
  - 夜晚與清晨案例從上述整局留下的存檔開始。
  - 失焦是送通知模擬，沒有真的切換視窗。
  - 首次執行有 4 項未過，原因都在測試腳本（敵人未進場就取位置、事件名稱寫錯、同伴先開了門又被測試關上、還沒停步就檢查），改的是測試，遊戲沒有為此修改。

只經由指令結構操作、沒有畫面的模擬（`python tools/dev/plans.py`，種子 1–3）：

| 玩法 | 結果 |
|---|---|
| 音箱放 A，走上層走廊 `a_corridor` | 3/3 全員到齊 |
| 音箱放 A，走下路 `a_low_road` | 1/3 過關且少一人，2/3 倒下 |
| 音箱放 B，走下路 `b_cen_early` | 3/3 全員到齊 |
| 音箱放 B，走走廊 `b_short_way` | 1/3 過關但無人到家，其餘失敗 |
| 不放歌走走廊 / 下路 | 0/3；1/3 |
| 停電立刻行動 `at_once` | 3/3 過關，但受傷或少人 |
| 空手獨活 `chased` | 3/3 |

- 上表在三種改動之前測得：導航成本改寫、清晨重試、點名時隱藏烹煮提示。改後只重跑了 `alone` 種子 2 與按鍵版 `a_all_home`，**整張表要重跑**。
- `b_short_way` 種子 2 用按鍵玩時曾經過關，結果會隨時機改變，B 走走廊是賭運氣，不是必敗。
- `too_late` 種子 1、2 的清晨尋人曾失敗；測試改成可重試後還沒重跑。
- 存檔佔用遊戲約 2–3 毫秒（原本約 30 毫秒）。
- 存檔、設定、輸入檢查 `core_check.gd`：84 項 PASS，failures: 0。

## 未測或未完成

- 聲音沒有人聽過，也沒有工具能代聽；音效代理未交最後報告。
- 沒有正式量過 1080p 幀時間，**不宣稱達到 60 FPS**。
- 三張同鏡位截圖、720p／1080p 完整截圖檢查、靜音可讀性檢查。
- A/B 對照只有模擬數據，還沒整理成正式紀錄；中途停歌與播完的對照、用罐子改道也未記錄。
- Windows 匯出、`ASSETS.md`（素材、授權、AI 使用清單）、操作說明、試玩觀察表。
- 獨立驗收（沒看過實作的測試者）與真人試玩：**待試玩**。
- 畫面、介面、音效三位子代理在用量上限時被中止，沒有最後報告。已掃描過危險呼叫，未逐行審查。交辦後未確認是否完成：
  - 畫面：水平門下移 8 像素、基地「有人在家」的小燈、夜間環境色。
  - 介面：`last_*` 存檔分組、`loaded` 事件提示、`hud.hurried` 標記與快轉提示。

## 已知問題

- 啟動時會出現一則著色器錯誤 `custom_samplers.has(...)`（`stage_set.gd`），畫面看來正常，原因未查。
- 測試腳本載入失敗時，引擎曾在結束時當掉（0xC0000005）；正常執行未見。
- `game/tests/ui_*_body.gd` 會刪除 `Settings.path`。測試一律透過 `tools/dev/sbx.py` 執行（各自獨立的使用者資料夾），不要直接對專案跑。
- `docs/CONTRACT.md` 還沒寫入：`loaded` 事件、`pilot.motion`、`Saves.new_run/write_later/finished/settle`、`last_*`、`hurry`、`hud.hurried`。

## 重現方式

```
python tools/dev/sbx.py main -- --headless -s res://tests/core_check.gd
python tools/dev/plans.py [玩法[:種子,種子]]
python tools/dev/cases.py [--fresh] [案例]
python tools/dev/sbx.py main -- --fixed-fps 30 --disable-vsync --resolution 1280x720 -s res://tests/play_keys.gd ++ a_all_home --play --seed 1 --unattended --shots D:/AI-Workspace/screenshots/RollCall/run
```

輸出在 `D:\AI-Workspace\test-output\RollCall`，截圖在 `D:\AI-Workspace\screenshots\RollCall`。

## 下一個最小改動

1. 重跑 `plans.py` 全表與 `cases.py`，確認目前版本的數字。
2. 確認三位子代理未完成的項目，補齊後做截圖檢查。
3. 匯出 Windows 版並驗證能獨立啟動，再補 `ASSETS.md` 與操作說明。
