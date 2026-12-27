# 《明天還要點名》開工方式

這是遊戲開發提示詞包。尚未建立遊戲程式。用 Claude Code 開啟這個資料夾，讓它有權限讀取同一層的兩份提示詞。下次在另一台電腦使用，請先依實際環境調整主提示詞內的 D 槽路徑。

## 1　Claude Code 開始製作

在 Claude Code 的模型選單用 `/model` 確認目前可用型號，建議 Opus 5.6（若有提供），也可使用 `/model opus` 選擇該供應商配置的 Opus。實際型號依帳號與設定而異。見 [Claude Code 模型設定](https://code.claude.com/docs/en/model-config)。

複製以下整段到 Claude Code。

> 請完整讀取目前資料夾的 CLAUDE-CODE.md，依照它直接製作《明天還要點名》的 M0 可玩版本。先做能親手推音箱、播歌引開感染者、推車救人和關門的 90 秒，再把校慶彩排到隔天點名接起來。請直接寫檔、執行、測試、修正，最後給我能啟動的入口、操作方式、實機畫面和未完成清單。若已有進度，從 STATUS.md 中未通過的第一項接續，保留現有成果。

## 2　Codex 驗收

等 Claude Code 完成一個可玩的版本、停止修改後，用 Codex 開啟同一個資料夾。若模型選單提供 GPT-6.3 Astra，可優先用它做跨檔案驗收，否則選帳號可用的編碼模型。見 [Codex 模型說明](https://developers.openai.com/codex/models/)。

> 請完整讀取 CODEX-REVIEW.md，按目前已完成的里程碑執行獨立驗收。先嘗試推翻「白天的佈置會改變今晚怎麼救人」這個賣點。請保留開發版本，將實際測到的結果和無法驗證的項目寫入新的 reviews 報告，並告訴我是否適合交給真人試玩。

## 3　Claude Code 修正與接續

> 請讀取 CLAUDE-CODE.md、STATUS.md 和 reviews 下對應目前版本的最新 Codex 報告。先重現最影響遊玩的問題，按優先順序修正，再跑原本會失敗的情境與回歸測試。把修正前後結果寫進 STATUS.md。若尚缺真人試玩，請先交付可啟動的試玩包與觀察表，保留長篇規劃。

## 參考依據

[《災變前夜》Steam 商店](https://store.steampowered.com/app/2093920/Dread_Dawn/?l=schinese) 提供校園求生、探索和防守的類型參考。[一則早期玩家討論](https://steamcommunity.com/app/2093920/discussions/0/4206994023676911319/) 提到入口不易辨識、操作與物品管理問題。這些回饋只用來提出可測的風險，不能代表所有玩家或現在的版本。本案的音箱、值班、點名、時數與關卡安排皆為設計提案。
