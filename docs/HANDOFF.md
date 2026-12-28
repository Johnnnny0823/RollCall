# 《明天還要點名》交接單

更新於 2026-12-29，給下一個帳號、下一個對話。**先看「現在在哪裡」與「接下來做什麼」**，其餘用到再查。

## 給使用者：換帳號之後怎麼開始

同一台電腦、同一個資料夾 `D:\AI-Workspace\worktrees\RollCall`，開新對話後貼這段：

> 請先完整閱讀 docs/HANDOFF.md，再讀 STATUS.md，然後從「接下來做什麼」的第一項繼續。回覆用繁體中文。可以自行分派子代理。

換了電腦的話，要一起搬：`D:\AI-Workspace\worktrees\RollCall`、`D:\AI-Workspace\scratch\RollCall\v05`、`D:\AI-Workspace\tools\godot\4.8`。

## 這是什麼

校園殭屍生存遊戲，Godot 4.8，2D 像素、俯視。使用者是企劃與玩家，AI 擔任總監、主程式、製作人，**直接做，不必每步討論**。原始企劃是 `CLAUDE-CODE.md`，但**使用者後來試玩說的話優先**，全部記在本檔、`docs/M2.md`、`docs/M3.md`。

## 現在在哪裡

- **0.6「社團與運動會」做完了**，第二次獨立驗收的結論是可以發布：運動會、社團攤位、資訊社與棕熊、人物的戲份。內容與結果在 `STATUS.md`，當初的決定在 `docs/NEXT.md`。
- **0.6.0 與 0.6.1 都已上傳 GitHub**，Release 附執行檔。0.6.1 是朋友試玩後的兩個修正，已經併進這個分支。
- **0.7「新校區」在分支 `v0.7-campus`**，工作資料夾 `D:\AI-Workspace\worktrees\RollCall-07`。做完了，第二次獨立驗收的結論是可以發布，還沒匯出成執行檔。內容在 `STATUS.md`，計畫在 `docs/CAMPUS.md`。**使用者說 0.6 驗收過了，這個分支的 PR 才可以合併。**
- 原始碼公開在 https://github.com/Johnnnny0823/RollCall （使用者 2026-12-27 同意）。除了上面那一條，之後的推送仍要先問。
- `scratch\RollCall\v05` 是舊的工作副本，內容已合回，之後**直接在正式專案改**。
- 測試細節與數字在 `STATUS.md`。

## 接下來做什麼

1. 請使用者驗收 0.6，並問：試玩心得與音量、好友們的性別與長相、角色分配好不好、宿舍的細節、開場能不能跳過、校慶路人裡的小孩要不要留。
2. 0.6 驗收過了之後，合併 0.7 的 PR，匯出 0.7.0（`export.py`），再問使用者要不要放 Release。
3. 之後照 `docs/M3.md`：0.8 班導與病嬌的主要戲份（線頭已經埋在 0.7：生命科學館的紀錄、系辦值班表、分機 6108）、`docs/M2.md` 的三群人與救援隊。

## 0.5 第一次獨立驗收的結果（2026-12-27，沒看過實作的子代理，用真鍵盤玩）

**結論：還不能發布，但很接近。** 從宿舍玩到第一晚停電，沒有當機、程式錯誤或卡死。大宿舍與畫面尺度兩項達成；徵兆與角色兩項部分達成。圖在 `D:\AI-Workspace\screenshots\RollCall\accept05\`（`s_*.png` 是總覽），腳本在 `scratch\RollCall\accept05\route.gd`。**已在 0.5.0 處理**，只有 12 與 14 是部分修好；以下留作紀錄。標「讀碼」的是只讀程式，沒有玩到。

| # | 缺點 | 怎麼重現、線索 |
|---|---|---|
| 1 | 揚塵家會跟丟，而且叫不回來。使用者要他「一直跟著」 | 東側逃生梯快速來回上下樓（1→2→1→2→3）。他停在 `wait`，按 Q 沒用；前一晚只有睡覺才會重設。看 `mates.gd` 的跟隨與跟丟、`eve.gd`。他說「我跟丟了，先待在這裡」用的是一般無線電，應該改成（訊息）或手勢 |
| 2 | 揚塵家不在旁邊時，拿點名簿的對話仍寫他拉你袖子；還會說樓上腳步聲停了，聽障的人不該聽到 | `eve_lines.gd`、`eve.gd` 拿簿子那段，要先判斷距離 |
| 3 | 說話的人顯示「門後的聲音」和一扇門的頭像，用在交誼廳電視、206 發燒的人、白天戶外的警衛 | `eve_lines.gd` 裡說話者是 `voice` 的句子 |
| 4 | 地圖每層都把宿舍寫成「dorm」；房間清單被切掉，少了 307、308；目標沒有圈起來 | `words.gd` 的 `MAP_SHORT` 沒有 dorm；`facts.gd` 的 `goal_zone` 沒有前一晚的目標；`panel_map.gd` |
| 5 | 前一晚按 J 寫「去找李晨恩…」但他們就在旁邊；按 B 寫「先回到教室，把兩扇門關好」 | 任務頁與背包頁要有前一晚自己的內容 |
| 6 | 還沒找到點名簿，按 Tab 就能打開它 | 前一晚步驟是 `FETCH` 時不該打開，改成一句提示 |
| 7 | 睡覺時畫面寫「躺著等天黑」，「WASD 起身」也沒作用 | 前一晚的休息提示要另寫 |
| 8 | 半夜 02:40 室友站著，說的是 22:00 的話；其他房間空的，床上沒人 | `eve.gd` 半夜那段把大家設成 `gone`，要有人躺在床上並有半夜的台詞 |
| 9 | 已經拿到簿子，班導仍在等，雪諾還答「我正要去拿」。常幫忙的同學、阿偉也一樣（讀碼） | `eve_lines.gd` 要有拿到之後的版本 |
| 10 | 蘇同學住 305，台詞卻是「我們同寢三年了」，主角住 306 | 改台詞 |
| 11 | 舍監說大門 12 點上鎖，02:42 卻走得出去 | 半夜鎖 `dorm_s`、`dorm_w`，或改台詞 |
| 12 | 早上的人群有三個一模一樣的人並排 | `eve.gd _daybreak` 的外型編號 |
| 13 | 前一晚跑步會讓體力上限從 100 掉到 58，睡覺也不會恢復。規格說不扣 | 前一晚不要扣上限，或進校慶前補滿 |
| 14 | 早上 206 說「床是空的，窗戶開著」，畫面上床上卻有一團藍色東西，也看不出窗戶開著、地上有水 | `stage_set.gd` 或 `dormdress.py` |
| 15 | 06:35 直接跳到 16:06，只有一張標題卡。阿偉提「昨天的水錢」，但遊戲裡沒有買水（讀碼） | 補一句過場文字；改台詞 |
| 16 | 第二天三位外校同學說另外五人在宿舍地下室，去了卻沒人（讀碼） | 改台詞，或真的把人放過去 |

另外兩個可以加強的地方：徵兆只有「滿四個」有一次作用，直接走最短路線只會注意到三個；晚上的走廊幾乎沒有人走動。

沒檢查：聲音、真的滑鼠手感、幀時間、第二天以後、執行檔。


## 使用者要的東西（目前方向）

- 學校叫「無比強洛克大學」。整體參考台灣大學與中原大學的感覺，但**遊戲裡不能出現真實路名或校名**。做法學《災變前夜》：災難前的徵兆、大宿舍、地圖與樓層；只學原則，不抄素材、文字、配置。
- 開場在超級大的學生宿舍，房間大、人很多、有地下室、男女同棟，每個人都在做自己的事。
- 主角「雪諾」。宿舍好友：揚塵家（聽障，會看人群，一直跟著主角，不會很快死）、李幹機（大家都喊「欸欸李幹機」）、李晨恩、黃羌登、千咚咚、阿偉、大西瓜、蘇同學、老詹。
- 三位外校高中同學，很強、會活下來：料子嫌、科承佑、尿沐風。
- 還要的角色：會情勒的班導、病嬌女同學、怪宗教預言者、很快死的漫畫通、穿全黑外套說「我是嘉豪」的嘉豪。
- 社團：圍棋、象棋、魔術、熱舞、啦啦隊、資訊社（黑客社，是劇情轉機）；校慶運動會、招生攤位、生物實驗室、游泳池、健康中心。
- 資訊社的**棕熊**（2026-12-28）：休學回來的延畢生，戴眼鏡、用電棒捲燙頭髮、愛吃速食店的薯條。兩個人以上的空間會緊張，耳朵紅、很慌、幫不上忙。早就連進國防部知道消息，貼文被當謠言刪掉；**只有單獨跟他在一起時他才會說**。
- 之後想要的：速食店（二樓兒童遊樂區）、包裹店、家具大賣場、會員制量販店、台灣街景、政府大樓與四位虛構政治人物。寫在 `docs/NEXT.md`，還沒排版本。
- 晚上的屍潮要看得見、成群跑來。更恐怖、更吵、更慌亂。人要多。
- 不喜歡：操作僵硬、背包難用、重複任務、卡住、東西莫名消失、感染者憑空出現。
- 已做的角色對應是我暫定的：李晨恩顧音箱、大西瓜坐推車、李幹機在保健室、揚塵家跟著走。**還沒問到**：好友們的性別與長相、這樣分配好不好、中原大學宿舍的細節。文字目前一律用「他」。

## 絕對不能做的事

- 不改 `CLAUDE-CODE.md`、`CODEX-REVIEW.md`、`START-HERE.md`。檢查：在 `docs` 上一層執行 `sha256sum -c docs/brief.sha256`。
- 不發布、不上傳、不推送 git、不付費、不安裝、不下載，除非使用者當次同意。不代叫 Codex。不碰 `c:\Users\xnikz\OneDrive\桌面\OS\myOSshell_project`。
- 不關使用者自己開著的 `RollCall.exe`（寫這份時 0.3.0 還開著）。不碰 `%APPDATA%\RollCall` 的存檔。不覆蓋 `D:\AI-Workspace\artifacts\RollCall` 裡已有的版本資料夾。
- **測試不准發出聲音**：引擎一律加 `--headless` 或 `--audio-driver Dummy`。
- 沒做到就說沒做到：沒聽過聲音、沒量過 60 FPS 就不能宣稱。不能用無敵、傳送、改狀態來證明「玩家過得了關」。
- 浴室畫面只能有頭、肩、小腿和毛巾；所有角色都是成年人；不拿聽障開玩笑；不放真實歌手、品牌、宗教。
- commit 訊息用英文，不加署名行。

## 檔案在哪裡

| 東西 | 位置 |
|---|---|
| 正式專案（git，分支 main，遠端 origin 在 GitHub，公開） | `D:\AI-Workspace\worktrees\RollCall` |
| 0.5 工作副本（沒有 git） | `D:\AI-Workspace\scratch\RollCall\v05`：`game`、`tools`、`docs_new`（0.5 的 HOWTO、ASSETS、CONTRACT）、`pics`（人物與房間圖） |
| 給玩家的執行檔 | `D:\AI-Workspace\artifacts\RollCall\<版本>\RollCall.exe` |
| 測試輸出、截圖 | `D:\AI-Workspace\test-output\RollCall`、`D:\AI-Workspace\screenshots\RollCall` |
| 引擎 | `D:\AI-Workspace\tools\godot\4.8\Godot_v4.8-stable_win64_console.exe` |
| 覆蓋前的備份 | `C:\Users\xnikz\.claude\backups\日期\` |
| 企劃與規格 | `STATUS.md` 現況、`docs/M3.md` 0.4 起的藍圖、`docs/M2.md` 生還者與救援隊、`docs/CONTRACT.md` 技術規格（第 10 節是 0.5） |

## 程式怎麼分

- `game/src/sim`：規則，每秒 60 步，不碰畫面。`world.gd` 是核心；`eve.gd` 前一晚；`friends.gd` 校慶的朋友；`mates.gd` 同伴；`infected.gd` 感染者；`days.gd` 日夜；`east.gd` 新校區的規則（淺水、點名鐘、布簾、鐵捲門）；`finds.gd` 要讀的東西與鑰匙；`visitors.gd` 校慶人潮；`outbreak.gd` 出事；`campus.gd` 地圖。
- `game/src/view` 畫面、`game/src/ui` 介面、`game/src/audio` 聲音：只讀世界狀態，靠 `world.events` 得知發生什麼。
- `game/src/core/lines.gd`、`eve_lines.gd`：台詞。`game/src/ui/words.gd`：介面文字。
- `game/data/map.json` 由 `tools/art` 的程式產生（宿舍在 `dormdef.py`、`dormdress.py`；新校區在 `eastdef.py`、`eastdress.py`、`eastpaint.py`），不要手改。地圖 512×213 格，每格 16 像素；樓上與地下室畫在地面層下方。
- 世界新增欄位時，`World.to_dict` 要手動列；其他類別的欄位會自動存。存檔版本 `World.VERSION`，舊版要能讀。

## 測試指令（在專案或 v05 的資料夾內執行）

引擎一律經過 `tools/dev/sbx.py`，它會先複製一份再跑，不會動到存檔。全機同時最多四個。`multi`、`plans`、`cases`、`siege` 共用同四格，**一次只能跑一種**。新增圖片、地圖或 `class_name` 後，第一次不要加 `--no-import`。

```
python tools/dev/multi.py --fresh core_check sim_rules sim_yang sim_eve sim_story:gate,scenes sim_story:stairs,locks,craft,people,saves sim_story:days sim_fair:crowd,suit sim_fair:cars,fire,spray,kinds,baby,saves sim_night:door sim_night:caught,cloth,table sim_night:song,street,dread
python tools/dev/multi.py ui_compile ui_text:1280 ui_text:1920 audio_check:events,assets,story audio_check:scenes,menus audio_check:places,box audio_check:fair,crowd
python tools/dev/cases.py --fresh          真鍵盤案例，約 13 分鐘
python tools/dev/plans.py                  整局模擬 24 局，約 10 分鐘
python tools/dev/sbx.py t4 --timeout 540 -- --headless -s res://tests/ui_flow.gd
python tools/dev/sbx.py t4 -- --resolution 1280x720 --audio-driver Dummy -s res://tests/view_check.gd
python tools/art/campuscheck.py            地圖走得到
python tools/dev/frames.py eve day night   幀時間，要單獨跑
python tools/dev/export.py                 匯出到 artifacts，版本號取自 game/project.godot
```

截圖：在 v05 執行 `python eveshot.py room dawn court`，輸出在 `D:\AI-Workspace\screenshots\RollCall\v05`。

git 一律這樣下（D 槽是 exFAT）：
`git -c safe.directory=D:/AI-Workspace/worktrees/RollCall -c maintenance.auto=false -c gc.auto=0 ...`

## 踩過的坑

- 畫面錯誤純規則測試看不到。第四位同伴曾讓畫面每一幀都出錯，是真鍵盤測試抓到的。加人、加同伴後一定要跑 `cases.py evening`。
- 測試機器人走樓梯會被瞬間帶到另一層，之後要重算目標。世界換新時，機器人的計時也要歸零。
- `python ... | cut` 會把輸出憋到最後才出現；輸出請直接寫進檔案。
- PowerShell 與 Bash 語法不要混用；含中文或跳脫字元的多行程式寫成檔案再跑。
- 使用者的遊戲開著、電腦降速時，幀時間會變成兩倍，不能當結論。
- `put()` 會默默不放擋到「要留空的地方」的家具：點名鐘和研究室的辦公桌都這樣消失過。看 `campuspaint.py` 印出的 `refused by put()`；東西本來就屬於那個錨點時，加 `own="錨點名"`。
- `sbx.py` 每次都重新複製原始碼。測試在跑的時候改 `game/`，會混到新舊兩版；要改就開另一個 git worktree。
- 新校區離宿舍東牆只有幾步。凡是「補一隻感染者」「算舊校區有幾隻」的地方都要用 `East.here` 分開。
- 四個引擎同時匯入 8192 寬的 `ground.png` 時，匯入檔可能寫壞（只有 56 位元組），之後每一局都印三行 `null value`。刪掉那一格的 `.godot\imported\ground.png-*`，不加 `--no-import` 再跑一次。
- 只數 `FAIL` 會漏掉東西：`ui_text` 印的是 `WRONG`。看 `exit` 後面的數字最準。
- 另一個工作資料夾的測試要用自己的盒子：前面加 `RC_BOX=v7`（`cases.py`、`plans.py`、`frames.py` 都認）。`RC_SEED=1` 可以換一個玩出來的早上。
- 完成前一定要請一位沒看過程式的子代理獨立驗收，作者不能驗自己。
