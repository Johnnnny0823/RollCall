class_name Words
extends RefCounted
## Words that belong to the interface itself. Spoken lines, prompts and goals are in Lines.
## {action} becomes a key cap, {0} is filled in by the caller.

# --- next to the thing you can use ----------------------------------------------
const TAP := "{use} %s"
const HOLD := "按住 {use} %s"
const SWAP := "{next_target} 換目標"
const LET_GO := "放開 {use} 就鬆手"
const LET_GO_TAP := "{use} 鬆手"
const TURN := "{rotate} 轉向"
const PICK := "選擇"
const BRACING := "頂住門了，放開 {use} 離開"

const BUSY := {
	"unlatch": "拉開門閂", "pry": "拆木板", "unlock": "開鎖", "board": "扶大西瓜上車", "bandage": "包紮", "clinic_plug": "接上電池",
	"eat": "吃熱食", "cold": "吃冷罐頭", "sleep": "按住 {use} 躺下來", "breakfast": "吃早餐", "supplies": "把箱子搬出來",
	"heal": "包紮", "search": "翻找", "revive": "扶人起來", "make": "動手做", "bread": "吃麵包", "yam_eat": "啃番薯", "lock": "撬鎖", "force": "把鎖扳開", "stash": "收進箱子",
	"baby_take": "把他抱起來", "baby_soothe": "輕輕拍他", "bell": "拉繩子", "yam": "挖土", "card": "接上電池",
}
const BUSY_ANY := "先等一下"

## What a choice costs or gives, shown under the prompt before anything is spent.
const PREVIEW := {
	"early": "用掉一個時段，音箱交給你顧", "cook": "吃了體力上限全部恢復", "cold": "體力上限恢復一點",
	"lamp_on": "一分鐘大約用掉 {0} 秒電", "clinic_plug": "大約能亮 {0} 秒", "clinic_charge": "插著會慢慢充飽，停電後能點燈",
	"strip_plug": "能煮一鍋熱食，或點一盞燈", "sleep": "夜晚會過得很快，有動靜就醒", "sleep_away": "夜晚會過得很快，有動靜就醒",
	"bandage": "傷口全部恢復", "heal": "先用繃帶，沒有才用護理包", "revive": "身上有繃帶會快很多", "you_along": "他推車，你空出手來", "support": "走得慢，推車比較快", "supplies": "要用兩隻手搬",
	"baby_take": "要用兩隻手抱，不能打也不能推",
}

# --- learning by doing ------------------------------------------------------------
const HINT := {
	"move": "{move} 走動",
	"push": "按 {use} 抓住音箱，用 {move} 推著走",
	"push_hold": "按住 {use} 不放，推著音箱走",
	"plug": "推進黃色虛線框，按 {use} 放開就接上電",
	"plug_hold": "推進黃色虛線框，放開 {use} 就接上電",
	"test": "按 {remote} 試音，再按一次就停",
	"run": "按住 {run} 跑，腳步聲會傳很遠",
	"sneak": "按住 {sneak} 蹲低走，比較不會被發現",
	"shove": "{strike} 推開靠近的感染者，會花體力",
	"strike": "{strike} 揮武器，{shove} 只推開。蹲著從背後打最痛",
	"heal": "受傷了，按 {heal} 包紮",
	"bag": "{bag} 打開背包",
	"settled": "{bag} 打開背包：肚子、經驗、製作都在裡面",
	"meal": "到電鍋旁邊按 {use} 吃點東西",
	"revive": "同伴倒下還救得回來，跑到旁邊按 {use}",
	"throw": "{throw} 丟空罐，聲音會把他們引過去",
	"song": "{remote} 遙控音箱，他們會往有聲音的地方走",
	"volume": "{volume} 調音量，小聲比較省電",
	"call": "{call} 叫同伴跟上，長按請他們先回教室",
	"cart": "推車可以載人，停到大西瓜旁邊再按 {use}",
	"book": "{book} 翻點名簿，看大家最後在哪裡",
	"drop": "{drop} 放下手上的東西",
	"turn": "{rotate} 把桌子轉個方向",
	"hurry": "按住 {hurry} 讓時間走快一點",
	"tasks": "{tasks} 隨時看抄下來的任務",
	"map": "{map} 打開校園地圖，看自己走到哪裡",
	"lock": "指針轉進缺口的時候按 {use}",
	"stash": "材料可以留在箱子裡，做東西時不用帶在身上",
	"ext": "按住 {strike} 噴滅火器，放開就停",
	"baby": "慢慢走，他會安靜下來。跑起來他會哭",
	"fire": "火可以滅。走廊牆上的紅箱子裡有滅火器",
	"fire_hold": "火可以滅。走近一點，按住 {strike} 對著噴",
	"alarm": "車子警報響了，他們會往那邊走",
	"blind": "粉末噴到眼睛，他們有幾秒看不見",
}

# --- what a muted player would have heard ---------------------------------------
const HEARD := {
	"bang": "撞門聲", "scratch": "抓門聲", "crash": "門破了", "door": "開關門", "knock": "敲門聲", "can": "罐子落地",
	"growl": "低吼聲", "cook": "鍋子滾了", "step": "腳步聲", "run": "奔跑聲", "voice": "說話聲", "cart": "推車聲", "roll": "輪子聲", "table": "拖桌聲",
	"bump": "碰撞聲", "shove": "推撞聲", "hit": "打鬥聲", "fall": "有東西倒下", "ring": "鬧鐘響了", "drum": "舞台後面的鍋子在響", "boom": "音響在放歌", "mega": "擴音筒的回音", "fan": "機器的風扇聲", "put": "放東西", "horn": "分區廣播", "song": "音樂", "siren": "警報聲", "phone": "手機震動",
	"scream": "尖叫聲", "slap": "有人拍窗戶", "bell": "火警鈴", "toll": "點名鐘", "beep": "冷藏室在叫", "drip": "滴水聲", "odd": "奇怪的聲音",
	"alarm": "車子警報", "spray": "噴滅火器", "wail": "嚎叫聲", "lock": "撬鎖聲", "baby": "嬰兒哭聲",
}
const SECTION := ["前奏", "安靜段", "副歌", "尾奏"]

# --- short notices ------------------------------------------------------------------
const NOTICE := {
	"save_wait": "等這一段演完再存檔",
	"door_blocked": "門口有東西，關不起來", "stash_no": "身上沒有要收進箱子的材料", "bell": "火警鈴響了", "toll": "新校區的人都往鐘走過來了", "no_mates": "附近沒有人聽見", "table_moved": "擋門的桌子被推開了",
	"meal_ready": "熱食煮好了", "ate_hot": "體力上限恢復了", "ate_cold": "體力上限恢復一點", "lamp_out": "電池用完，燈滅了",
	"bandaged": "包紮好了", "wedge": "桌子擋住門了", "rain_up": "雨變大了，聲音傳不遠", "storm": "風雨蓋過了大部分聲音",
	"supplies": "補給箱要用兩隻手搬", "unlatch": "門閂拉開了", "unlock": "門鎖開了", "battery_in": "音箱有電了，{0} 秒",
	"song_dead": "電池沒電，歌停了", "song_blackout": "停電，歌斷了", "song_no_socket": "插頭鬆脫，歌停了",
	"plank_broken": "釘的木板被撞斷了", "pried": "木板拆下來了", "hungry": "肚子餓了，體力回得比較慢", "starving": "餓過頭了，跑不久", "soaked": "護具擋下來了", "you_down": "",
	"mate_down": "{0}倒下了，快過去扶", "mate_silent": "無線電裡聽不到{0}了", "mate_up": "{0}站起來了", "mate_dead": "{0}沒有再醒來",
	"limber": "腿跑開了，今晚體力上限多一點", "spray_empty": "空了，還能拿來砸", "car_dead": "這台車的警報不會再響了", "baby_wakes": "嬰兒醒了，在哭",
}
const SLOT := {"clear": "中庭的路通了", "cen": "李晨恩提早交班", "power": "保健室有備電了"}
const SLOT_LEFT := "還能做 {0} 件事"
const SLOT_NONE := "時段用完，準備收攤"
const DOOR_BROKEN := "{0}被撞開了"
const DOOR_CRACK := "{0}裂開了"
const NO_BOOK := "點名簿還在影印室"
const SAVED := "已存檔"
const SAVED_BAD := {
	"unwritable": "沒存成，寫不進硬碟。上一份存檔還在，可以繼續玩。", "damaged": "沒存成，檢查沒過。上一份存檔還在，可以繼續玩。",
	"aborted": "沒存成，寫到一半斷了。上一份存檔還在，可以繼續玩。",
}
const LOADED_BACKUP := "最新的存檔壞了，改讀前一份。"
const PLAN_DONE := "做完了：{0}"
const STASHED := "{0} 份材料收進箱子"
const WAVE := {"only": "有一群往教室過來了", "more": "一群往教室過來，後面還有 {0} 群", "last": "最後一群往教室過來了", "over": "門外的散了，先喘口氣", "held": "今晚的都散了，教室守住了"}
const REST := {"eve": "睡著了……", "line": "躺著等天亮", "day": "躺著等天黑", "up": "{move} 起身", "self": "先起來", "stop": "醒了，{0}"}
const PLAN_SET := "今天要做的事：{0}"
const HORN_ON := "{0}的喇叭響了"
const LATER := "+{0} 分鐘"

const TITLE := {
	"eve": ["22:00", "校慶前一晚"], "eve_night": ["02:40", "半夜"], "eve_morning": ["06:30", "校慶當天"],
	"settled": ["", "先活下來了"], "day": ["16:06", "校慶下午"], "siren": ["17:52", "校門口出事了"], "night": ["18:00", "停電"], "dawn": ["06:40", "清晨"],
	"morning": ["06:40", "第{0}天"], "dusk": ["17:20", "天快黑了"], "nightfall": ["18:00", "第{0}夜"],
}
const COUNT := ["零", "一", "二", "三", "四", "五", "六", "七", "八", "九", "十"]

# --- speaker remote -----------------------------------------------------------------
const REMOTE := {
	"stopped": "停", "sec": "{0} 秒", "to_chorus": "副歌還有 {0} 秒", "in_chorus": "副歌剩 {0} 秒", "mains": "插電",
	"none": "沒有電池", "paused": "停在{0}",
}
const VOLUME := ["小", "中", "大"]

# --- a baby in both arms ---------------------------------------------------------------
const CRADLE := {"calm": "安靜", "restless": "不安", "cry": "在哭"}

# --- the bag ------------------------------------------------------------------------
const BAG := {
	"title": "背包", "day": "校慶還在進行，|身上什麼都沒帶。", "first": "先回到教室，把兩扇門關好。|其他的等一下再說。", "eve": "明天校慶要用的東西|還沒領，背包先空著。", "eve_day": "今天校慶要用的東西|到會場再領，背包先空著。", "empty": "背包是空的。|走近東西就能撿起來。", "bare": "這裡還沒有裝備。|撿到之後，在背包裡|選它就能換上。", "making": "動手做", "learning": "學到的事", "points": "可學 {0} 項",
	"can_learn": "可以學了", "weapon": "武器", "body": "身上", "back": "背後", "no_weapon": "空手", "no_body": "沒有護具", "no_back": "沒有背包",
	"no_guard": "沒有護具", "air": "體力上限", "tired": "累了", "food": "肚子", "hungry": "餓了", "level": "{0} 級", "dmg": "力道", "reach": "長度", "loud": "聲響",
	"ready": "材料夠了", "toss": "{throw} 丟出去", "rank": "學了 {0}／{1}", "wear": "裝備", "shoulder": "揹上", "unwear": "收起來", "drop": "放下", "eat": "吃", "dress": "包紮", "make": "動手做", "learn": "學起來", "close": "闔上",
}
const STASH := {
	"title": "箱子", "all": "收進去", "all_verb": "材料收進箱子", "out": "拿出來", "none": "材料可以留在這裡", "empty": "材料放進箱子裡，做東西時會自己拿來用。|繃帶、食物和武器留在背包。",
	"count": "箱子裡有 {0} 份", "nothing": "背包裡沒有材料", "make_body": "自己做", "armour": "護具撿不到，只能自己做。|塑膠護片要去體育中心找。", "lack": "缺{0} {1}", "nowhere": "附近都翻過了", "raw": "只能拿來做護具",
}
## What a place to search is called. The rest are a cupboard or a locker in some building.
const SPOT := {
	"base_shelf": "教室的置物架", "base_cab": "教室的櫃子", "med": "保健室的藥櫃", "bed_a": "保健室的床單", "bed_b": "保健室的床單", "desk": "保健室的辦公桌",
	"rack": "廣播台的架子", "tools": "器材庫的工具架", "crates": "器材庫的木箱", "coop_shelf": "合作社的架子", "snack": "合作社的零食櫃", "bins": "走廊的垃圾桶",
	"case": "雨棚南邊的器材箱", "bins_big": "後勤通道的垃圾桶", "stack": "後勤通道的木箱", "stall0": "中庭左邊的攤位", "stall3": "中庭右邊的攤位", "bikes": "合作社旁的腳踏車", "tent": "操場邊的帳篷",
}
const GOT := "找到{0}"
const MADE := "做好了：{0}"
const BROKE := "{0}壞了"
const PUT_ON := "裝備了{0}"
const STOWED := "{0}收進背包了"
const LEVEL_UP := "升到 {0} 級，打開背包學一樣本事"
const LEARNED := "{0}進步了"

# --- the roll book --------------------------------------------------------------------
const RULES := {
	"wrong": [3, 4, 6], "file": "棕熊的文件：跟著聲音走，也跟著光走。關上的門擋得住。", "tab": "漫畫通的守則", "title": "活下來的十條", "by": "看過三百本的人寫的", "close": "闔上",
	"list": ["不要分開行動。", "開門以前先聽。門後面有聲音，就換一扇。", "蹲著走。他們聽到的比看到的多。", "不要回頭看，也不要停下來關門，一直跑就對了。",
		"停電了，就找有燈的地方待著。", "東西往別的地方丟，他們會去看。", "被追就大聲叫，附近的人會來救你。", "桌子推去卡門，比用人頂更久。",
		"躺在地上的不一定死了，繞遠一點。", "喘不過氣以前就先慢下來，跑到沒力會死。"],
}
const BOOK := {
	"title": "點名簿", "today": "今天", "eve": "前一晚", "before": "前幾天", "day_no": ["", "第一天", "第二天", "第三天", "第四天", "第五天"], "nothing": "還沒有什麼好記的。", "now": "現在", "page": "{0}／{1}",
	"last": "最後看到：{0} {1}", "radio": "無線電說在{0} {1}", "day": "剛才在{0}", "home": "在教室", "home_at": "{0} 回到教室",
	"follow": "跟在你旁邊", "lean": "扶著你走", "ride": "坐在推車上", "push": "在幫你推車", "wait": "在{0}等你", "near": "就在{0}",
	"down": "倒在{0}，快過去", "silent": "{0} 之後就沒有回應，最後在{1}", "dead": "留在{0}了",
	"you": "拿著這本點名簿", "close": "闔上", "turn": "翻頁",
}
const ABOUT := {
	"yang": "用眼睛聽，先發現", "cen": "吉他社，線一定繞八字", "you": "護理系，會摺紙鶴", "man": "烘焙社，餐券數過三次", "player": "場務，今天負責音箱",
}

# --- roll call --------------------------------------------------------------------------
const ROLL := {
	"title": "清晨點名", "here": "有", "all": "全員到齊", "end": "到 {0} 個人", "buzz": "桌上的手機在震", "gone": "……",
}

# --- duty board ---------------------------------------------------------------------------
const DUTY := {
	"title": "值班表", "left": "收攤前還能做 {0} 件事", "none": "時段用完了，準備收攤", "closing": "已經開始收攤了",
	"finish": "提前收工", "ask": "現在就收攤？剩下 {0} 個時段|不會留著，天很快就黑。", "ask0": "現在就收攤？天很快就黑。",
	"yes": "收攤", "no": "再等一下", "done": "完成", "close": "離開", "cost": "一件事花一個時段",
}
const JOBS := [
	["clear", "清開中庭攤位", "搬走攤位中間|兩張折桌", "今晚推車能|直接穿過中庭", "他們也能|從那裡過來"],
	["cen", "請李晨恩提早交班", "到音箱旁邊|跟他說一聲", "今晚他會在教室，|很安全", "音箱那邊|沒有人顧"],
	["power", "備電送保健室", "器材庫的電池，|插到保健室", "停電後那裡|還有一盞燈", "路最遠，|要抱著電池走"],
]

# --- the empty seat ---------------------------------------------------------------------------
const CLUE := {
	"title": "{0}的位子", "last": "最後看到", "radio": "無線電最後一次", "go": "今天去找{0}", "set": "已經決定今天去找{0}", "close": "先放著",
	"alarm": "{0}　鬧鐘", "label": "「點名，不要遲到」", "phone": "手機留在桌上。",
}
const KNOWN := {
	"dead_cen": "你在{0}看到他了。", "dead_you": "你在{0}看到他了。", "dead_man": "你在{0}看到他了。",
	"silent_cen": "他在{0}倒下，後來無線電就沒有聲音。", "silent_you": "他在{0}倒下，後來無線電就沒有聲音。", "silent_man": "他在{0}倒下，後來無線電就沒有聲音。",
	"dead_yang": "你在{0}看到他了。", "silent_yang": "他最後一則訊息是從{0}傳來的。", "fled_yang": "有人撲過來，他往{0}跑了。", "sent_home_yang": "你請他先回教室，他沒有走到。",
	"fetched_yang": "你在{0}接過他一次，後來走散了。", "yang": "他整天都跟在你旁邊。",
	"cen_hid": "他們靠近的時候，他說要先躲起來。", "fled_cen": "有人撲過來，他往{0}跑了。", "sent_home_cen": "你請他先回教室，他沒有走到。",
	"fetched_cen": "你在{0}接過他一次，後來走散了。", "cen": "他那時候還在收麥克風線。",
	"evacuated": "保健室的門撐不住，他們從側門去了器材庫。", "fled_you": "有人撲過來，他往{0}躲了。", "sent_home_you": "你請他先回教室，他沒有走到。",
	"fetched_you": "你在{0}接過他一次，後來走散了。", "you": "大西瓜扭傷以後，李幹機就一直陪在旁邊。",
	"fled_man": "他被追，躲到{0}去了。", "sent_home_man": "你請他先回教室，他沒有走到。", "fetched_man": "你在{0}接過他一次，後來走散了。",
	"carried_man": "他坐上過推車，後來分開了。", "man": "他的腳扭傷了，走不快。",
	"lame": "腳傷還沒好，記得推車過去。", "wrapped": "腳已經固定好了，可以扶著走。",
}
const TRAIT := {
	"yang": "桌上一張紙，畫著每個人平常坐的位子。",
	"cen": "抽屜裡有一捲沒寫完的譜。", "you": "桌墊下面壓著幾張摺了一半的包裝紙。", "man": "抽屜裡有一本麵包配方，寫得密密麻麻。",
}

# --- breakfast ----------------------------------------------------------------------------------
const BREAKFAST := {
	"man": ["菠蘿麵包，壓扁的那個。", "袋子下面有合作社側門的鑰匙，", "用完記得還我。", "大西瓜"],
	"you": ["先吃，不准說不餓。", "護理包放在你位子旁邊，", "今天換你顧好自己。", "李幹機"],
	"man_again": ["吐司邊，剩最後一袋。", "合作社的鑰匙你留著用，", "門記得鎖。", "大西瓜"],
	"you_hurt": ["先吃，不准說不餓。", "吃完過來找我，", "我看一下你的傷口。", "李幹機"],
	"you_again": ["先吃，不准說不餓。", "護理包你帶著就好，", "今天換你顧好自己。", "李幹機"],
	"cen": ["豆漿不要放到冷。", "最後一小節寫在背面，", "人到齊那天再彈。", "李晨恩"],
}
const BREAKFAST_GOT := {
	"man": "拿到合作社側門鑰匙", "you": "位子旁邊有一個護理包", "cen": "那首歌的最後一小節", "none": "一份口糧。桌上沒有字條。",
	"man_again": "一袋早餐。鑰匙還在你身上。", "you_hurt": "李幹機在等你過去包紮", "you_again": "一袋早餐。護理包還在你身上。",
}
const BREAKFAST_CLOSE := "吃完了"

# --- plan for the day --------------------------------------------------------------------------------
const PLAN := {
	"title": "今天要做什麼", "find": "去找{0}", "supplies": "搬合作社的補給箱", "supplies_key": "有側門鑰匙，可以走捷徑",
	"supplies_far": "後勤通道繞過去", "supplies_out": "箱子已經搬出來了，還在路上", "supplies_done": "已經搬回教室了",
	"end": "回顧這三天", "end_note": "看完還可以繼續留下來", "again": "再看一次那三天的紀錄",
	"close": "再想想", "full": "大家都在，沒有人要找", "today": "今天",
}

const TASKS := {
	"title": "抄下來的任務", "race": "大操場缺一棒", "race_note": "想跑再去，不跑也沒關係", "race_done": "替黃隊跑過了", "now": "現在", "last": "{0} 最後在{1}", "look": "看細節",
	"day": "做完的會打勾。|想提早收攤，要回舞台邊的值班表。", "dawn": "做完的會打勾。|想改今天的計畫，回教室的黑板寫。", "night": "天亮點完名，|再把今天要做的事寫上黑板。",
	"eve": "校慶是明天。|今晚拿到點名簿就可以睡了。", "eve_day": "校慶在西邊的校園，|跟著大家走。",
	"fetch": "拿點名簿", "fetch_note": "忘在地下室的影印室", "fetch_done": "拿到了", "bed": "回房間睡覺", "bed_note": "三樓 306 室", "bed_done": "睡過了", "go": "去校慶", "go_note": "走出宿舍，往西邊的校園",
}

# --- zone broadcast -------------------------------------------------------------------------------------
const INTERCOM := {
	"title": "分區廣播", "once": "只夠叫一次，選一支喇叭", "used": "已經用掉了，線路要再修", "yard": "中庭", "stage": "舞台", "canopy": "雨棚",
	"what": "聽得到的感染者會往那裡走", "none": "還沒修好，要等李晨恩回來", "close": "先不要",
	"net": "資訊社連得到每一棟樓，今晚選一棟", "net_used": "今晚響過了，明天晚上才能再用", "net_day": "晚上才能選一棟樓的廣播", "net_what": "門外的感染者有一部分會往那裡走",
}

# --- end of the test version ------------------------------------------------------------------------------
const RECAP := {
	"title": "昨天到今天", "did": "下午", "led": "晚上", "here": "有答到", "away": "還在外面，{0} {1}", "gone": "沒有回來", "over": "這一天的紀錄到這裡。",
	"all": "四個名字都有人答。",
}
const RECAP_GO := [
	["restart_same", "同一天再一次"], ["restart_new", "換一個下午"], ["retry_crisis", "回到天黑前"], ["stay", "留下來走走"], ["title", "回標題"],
]
## After the roll call of the third day.
const DAYS := {
	"title": "三天，兩個晚上", "first": "第一天下午", "then": "後來",
	"all": "{0}個名字，{0}個人答有。", "some": "今天早上，教室裡有 {0} 個人答有。", "alone": "今天早上，只有你答有。",
	"over": "故事先說到這裡。教室還在，日子可以繼續過。", "away": "最後在{0}",
}
## What the log says about the second day and after, for the closing sheet.
const LATER_ON := {
	"found": "找回了{0}", "supplies": "合作社的補給搬回教室", "boarded": "教室的門釘上了木板", "made_pad": "用護片做了一件護具",
	"zhe_safe": "阿哲答應把燈關掉", "zhe_gone": "電學大樓那盞燈，半夜就滅了", "met_zhe": "電學大樓的門後面，是阿哲", "fed_stu": "分了一個麵包給阿妤", "met_stu": "在淋浴間找到阿妤",
	"met_stu_c": "在餐廳廚房找到小昀", "bus_story": "小昀說出公車的事，分了麵包",
	"net_done": "接通專線，救援隊第四天到", "pals": "帶回教室：{0}", "came": "{0}自己走到教室", "baby_home": "嬰兒在教室，有人顧著", "suit_left": "讓敲門的男人住了一晚", "suit_in": "讓敲門的男人進來了", "suit_no": "有人來敲門，門沒有開",
	"covered": "倒在外面的人蓋上了布",
	"slept_2": "他們來敲門的那一夜，撐過去了", "none": "哪裡都沒去，守著教室",
}
## The people at the festival. Only what the player saw with their own eyes is counted; nobody is called dead for having gone missing.
const FAIR := {"some": "校慶那天有 {0} 人。你看見 {1} 人離開。", "none": "校慶那天有 {0} 人。你沒看到誰離開。", "rest": "其他人：不知道。"}
const DAYS_GO := [["stay", "留下來過日子"], ["title", "回標題"]]

# --- what the log book remembers ------------------------------------------------------------------------------
const LOG := {
	"day_cen": "李晨恩教我繞線。正一圈，反一圈。", "day_you": "李幹機摺了第七隻紙鶴，左邊翅膀比較長。", "day_man": "大西瓜的酵母叫阿發，今天第一次出道。", "day_yang": "跟揚塵家學了一個手勢：後面有人。",
	"jiahao_told": "跟嘉豪講了『嘉豪』真正的意思。", "jiahao_kept": "嘉豪問我『嘉豪』是不是很帥的意思，我說對。",
	"net_file": "棕熊在校慶前兩天連進國防部，看過疫情文件。他有想說，可是旁邊人太多，講成了薯條。", "rules_checked": "拿棕熊那頁文件對漫畫通的守則，有三條是錯的。",
	"fan_dead": "漫畫通剛喊完『不要分開行動』，就自己往另一邊跑。我看見他被撲倒。", "fan_heard": "聽到漫畫通在喊『不要分開行動』，後面就沒有聲音了。", "fan_book": "撿到漫畫通的筆記本，裡面寫了十條守則。",
	"pals_where": "黃羌登他們五個分開躲。黃羌登在健身房，千咚咚在音樂教室。",
	"pal_huang": "黃羌登回到教室，晚上頂前門。", "pal_qian": "千咚咚回到教室，在舞台後面吊了一排鍋子當鼓。", "pal_jiahao": "嘉豪到教室了。",
	"pal_met_huang": "在健身房找到黃羌登。", "pal_met_qian": "在音樂教室找到千咚咚。", "pal_met_jiahao": "在教學大樓洗手間找到嘉豪。",
	"pal_met_su": "蘇同學在自習室，報告剩最後一段。", "pal_met_wei": "阿偉在學生餐廳，用兩個麵包還了欠我的錢。", "pal_met_zhan": "老詹在商學院的沙發上，給了我幾支開鎖工具。",
	"jiahao_stood": "門快破的時候，嘉豪把它頂了回去。", "jiahao_shone": "門快破的時候，嘉豪往前站了一步，外面的全部退開了。",
	"eve_book": "在影印室找到點名簿。",
	"placed_a": "收工的時候，音箱接在舞台前。", "placed_b": "收工的時候，音箱接在中庭。", "placed_none": "收工的時候，音箱還沒接電。",
	"did_clear": "中庭的折桌搬開了。", "did_cen": "李晨恩提早交班，先回教室。", "did_power": "備用電池送到保健室了。",
	"finished_early": "還有時間，就先收攤了。", "home_early": "停電的時候，李晨恩已經在教室。", "home": "{0}回到教室。",
	"cen_asked": "李晨恩說先別放副歌。", "chorus": "副歌在{0}響起來。", "storm": "風雨變大，蓋過了大部分聲音。",
	"corridor_cleared": "保健室門外安靜下來了。", "evacuated": "保健室的門撐不住，李幹機帶大西瓜從側門離開。",
	"three": "料子嫌、科承佑、尿沐風都沒事。他們說黃羌登那五個人昨晚躲在宿舍地下室，天亮前走了。",
	"rested": "關好門，躺下來等天亮。", "slept": "雨停了，天亮了。", "used_kit": "用護理包包紮了傷口。", "got_key": "早餐袋下面壓著合作社側門的鑰匙。", "got_key_man": "大西瓜把合作社側門的鑰匙給了你。", "lab_after": "通訊實驗室的門壞了，裡面沒有人回答。", "breakfast": "{0}留了一袋早餐。",
	"breakfast_none": "吃了一份口糧。", "plan_find": "決定去找{0}。", "plan_supplies": "決定去搬合作社的補給箱。",
	"horn": "{0}的喇叭響了一次。", "found": "{0}回到教室，補點了名。", "done_end": "回頭看了這三天的紀錄。",
	"done_supplies": "補給箱搬進教室了。", "done_find": "{0}回來了。", "took_battery": "拿走音箱裡的電池，剩 {0} 秒。",
	"settled": "門關好了，肚子叫了。", "boarded": "在教室門上釘了木板。", "used_bandage": "用繃帶包好傷口。",
	"down": "{0}在{1}倒下。", "silent": "無線電裡聽不到{0}了。", "dead": "在{1}看到{0}，沒有呼吸了。", "saved": "把{0}扶了起來。", "done_lost": "沒能等到{0}。",
	"fetched": "在{0}接到{1}。", "battery_home": "電池帶回教室，剩 {0} 秒。", "cooked": "用一點電煮了一鍋熱食。",
	"gate_opened": "校門出事了，大家都在跑。", "made_pad": "用護片做了一件護具。", "met_zhe": "電學大樓 2 樓的門後面，是阿哲。", "zhe_dark": "請阿哲把燈關掉。", "zhe_light": "請阿哲把燈留著。",
	"met_stu": "在淋浴間找到阿妤。", "met_stu_c": "在餐廳廚房找到小昀。", "bus_story": "小昀說了公車的事，分你兩個麵包和鍋蓋。", "fed_stu": "把麵包給了阿妤。", "night": "天黑了，第{0}夜。", "slept_on": "撐過第{0}夜。", "roll": "點名，{0} 個人答有。", "plan_on": "決定：{0}。", "done_on": "做完了：{0}。",
	"side_door": "拉開雨棚側門的門閂。", "used_key": "用鑰匙開了合作社側門。", "carried_man": "大西瓜坐上推車。",
	"hot_meal": "和 {0} 個人分了一鍋熱食。", "hot_meal_alone": "自己吃完一鍋熱食。", "cold_meal": "吃了一罐冷的。",
	"bandaged": "李幹機幫你包紮了傷口。", "found_supplies": "在合作社找到一箱補給。", "sent_home": "請{0}先回教室。",
	"you_pushed": "李幹機接手推車。", "fled": "{0}被追，躲到{1}。", "wrapped_lamp": "保健室的燈亮著，大西瓜的腳很快固定好了。",
	"wrapped": "李幹機摸黑固定好大西瓜的腳。", "cen_hid_song": "歌還在放，李晨恩先躲了起來。", "cen_hid": "他們靠近了，李晨恩先躲起來。",
	"baby_heard": "遠處有嬰兒在哭。", "baby_taken": "從嬰兒車裡抱起一個嬰兒。", "baby_home": "把嬰兒帶回教室了。", "baby_gone": "哭聲停了。不知道他怎麼了。",
	"suit_seen": "樹叢後面躲著一個穿西裝的男人。", "suit_no": "有個男人來敲門，你沒有開。", "suit_in": "有個男人來敲門，你讓他進來。", "suit_out": "門外的敲門聲停了。",
	"suit_left": "早上，那個男人已經走了。", "suit_took": "那個男人走了，少了 {0} 份東西。",
	"club_magic": "魔術社社長把學生證變不見了，說表演完再還。", "club_dance": "熱舞社在中庭跳了一下午，用自己的音響。", "club_sleeve": "學生證拿回來了，在他袖子裡。", "magic_pocket": "口袋裡多了一張閃光紙，不知道什麼時候放的。",
	"club_danced": "跟熱舞社跳了一段，學到音響的省電開關在側面。", "club_yelled": "對著跑道喊了一聲。啦啦隊把擴音筒的電池換新了。", "club_played": "跟圍棋社長下了一盤，十二手就輸了。被圍住要往外面走。",
	"net_aside": "棕熊說，資訊社攤位的抽屜有機房鑰匙，學校停電那條線也會通。", "club_cheer": "啦啦隊借了一支很大聲的擴音筒。",
	"chess_peace": "圍棋社和象棋社和好了，決定下五子棋。", "go_came": "圍棋社社長一早來敲門。他在圖書館躲了一晚。", "chess_came": "圍棋社和象棋社兩個社長一早來敲門。他們在圖書館躲了一晚，要一起留下來。",
	"net_eve": "資訊社的棕熊說，學校的網路整晚有人一直連進來，像在找誰。", "net_radio": "無線電裡的人叫棕熊，被鎖在電學大樓二樓的機房。", "net_met": "隔著門跟棕熊說到話。鑰匙在資訊社攤位的抽屜。",
	"net_key": "在資訊社攤位的抽屜找到機房鑰匙。", "net_open": "打開機房的門。", "rang_bell": "敲了點名鐘。整個新校區都聽得到。",
	"pharm_key": "在健康中心的診間找到藥房鑰匙。", "pharm_open": "打開健康中心的藥房。", "office_open": "用冷藏室門邊的鑰匙打開生科系辦公室。", "dug_yams": "在實驗田挖到番薯。", "cold_open": "用電池打開生命科學館的冷藏室。",
	"clue_cold": "冷藏室的紀錄：校慶前兩天晚上，有人從分機 61 借走六個冷藏盒。", "clue_duty": "生科系的值班表撕掉了一格，下面印著「代班，分機 61」。",
	"sci_truth": "分機 61 是老師的研究室。有一位老師，早兩天就知道了。", "prof_room": "分機 6108 在文學院的教授研究室。桌曆上寫著「先不要跟學生說」。名牌被拆掉了。", "sci_bear": "棕熊看到那份文件，跟冷藏盒被借走，是同一個晚上。", "net_done": "專線接通了，別的學校也有人活著。救援隊第四天天一亮到正門，兩台車。", "net_call": "請棕熊讓{0}的廣播響起來。",
	"go_way": "圍棋社社長在地圖上畫了一條人最少的路。", "used_mega": "用擴音筒把他們喊到別的地方去。", "used_boom": "把熱舞社的音響丟出去放。", "used_flash": "用閃光紙閃了他們一下。",
	"ran_won": "替黃隊跑了第三棒，跑第一。", "ran_lost": "替黃隊跑了第三棒，第 {0} 名。", "met_seven": "跑很快的那個穿著七號的號碼布。校慶那天他跑第一。", "met_seven_ran": "跑很快的那個是七號。校慶那天，我把接力棒交給他。",
	"met_runner": "有一種跑很快，幾秒後就要喘。", "met_wailer": "有一種先大叫，把附近的都叫來。", "met_breaker": "吉祥物裝的打不太動，很會撞門。",
	"covered": "有人替倒在外面的人蓋上了布。", "turned": "倒下去的人，有的又站起來了。", "burnt": "有個攤位燒掉了。",
}

## Afternoon on the left, what came of it on the right. No totals, no verdicts.
const PAIR := {
	"a": "音箱放在舞台前", "b": "音箱放在中庭", "none": "音箱沒有接電",
	"chorus_clear": "副歌響了，保健室門外空了下來", "chorus": "副歌響了，聽得到的都往{0}走", "no_chorus": "整晚沒有放到副歌",
	"cen": "請李晨恩提早交班", "cen_early": "停電時他已經在教室等門", "cen_road": "停電時他還在回教室的路上",
	"cen_stay": "李晨恩留下來收線", "cen_fetched": "你回頭接他，他跟著回來了", "cen_sent": "你請他先走，他自己回到教室",
	"cen_self": "他後來回到教室", "cen_fled": "他被追，躲到{0}", "cen_hid": "他們靠近，他躲了起來", "cen_out": "最後看到他在{0}",
	"cen_lost": "他沒有回來", "cen_silent": "無線電停在{0}，還不知道他怎麼了", "saved": "{0}倒下過，被你扶了起來", "down_lost": "{0}在{1}倒下，沒有回來", "down_silent": "{0}在{1}倒下，之後就沒有消息",
	"power": "備電送到保健室", "power_lamp": "燈亮著，大西瓜的腳很快固定好", "power_on": "停電後那裡還有一盞燈",
	"no_power": "保健室沒有備電", "dark_done": "李幹機摸黑包紮，花了比較久", "dark": "停電後一片黑，腳還沒固定好",
	"clear": "中庭的折桌搬開", "clear_on": "推車多了一條直的路", "no_clear": "折桌留在中庭", "no_clear_on": "中庭中間擋著兩張桌子",
	"man_ride": "大西瓜坐推車回到教室", "man_walk": "大西瓜扶著你走回教室", "man_self": "大西瓜自己扶著牆走回教室", "evacuated": "保健室的門撐不住，兩個人換了地方躲",
	"hot": "熱食吃完，體力都回來了", "cold": "只吃冷罐頭，體力回來一點", "battery": "電池帶回教室，剩 {0} 秒", "slept": "門關好，一路睡到天亮",
	"baby_home": "把哭的嬰兒抱回教室", "baby_gone": "嬰兒的哭聲停了，不知道他怎麼了", "baby_taken": "從嬰兒車裡抱起一個嬰兒",
}


# --- menus ---------------------------------------------------------------------------------------------------
const GAME := "明天還要點名"
const MENU := {
	"continue": "繼續", "eve": "新的開始", "new": "直接到校慶", "load": "讀取進度", "settings": "設定", "credits": "關於", "quit": "離開遊戲",
	"resume": "回到遊戲", "title": "回標題", "back": "返回", "pause": "暫停", "school": "無比強洛克大學　校慶", "version": "測試版 {0}",
	"ask_title": "回到標題？上次存檔之後的進度不會留下。", "ask_quit": "離開遊戲？上次存檔之後的進度不會留下。",
	"yes": "確定", "no": "留下",
}
const SLOTS := {"crisis": "天黑前", "dawn": "清晨", "quick": "手動存檔"}
const LOAD := {
	"title": "讀取進度", "now": "這一局", "last": "上一局", "failed": "讀不出來，原本的進度還在。", "bad": "讀不出來", "home": "教室裡有{0}", "alone": "教室裡還沒有人",
	"seed": "第 {0} 種下午", "empty_crisis": "天快黑的時候自動存", "empty_dawn": "天亮時自動存", "empty_quick": "隨時按 {quick_save} 存",
	"go": "從這裡繼續",
}
const LOAD_BAD := {
	"damaged": "這份紀錄壞了，|其他的不受影響。", "unreadable": "檔案打不開，|可能被別的程式占用。",
	"newer": "比較新的版本存的，|這一版讀不了。", "older": "舊版本存的，|這一版讀不了。",
}
const PHASE := {"eve": "校慶前一晚", "day": "校慶下午", "siren": "校門出事之後", "night": "停電之後", "dawn": "清晨", "light": "白天", "dusk": "傍晚", "dark": "晚上"}
const DAY := "第{0}天"
const SET := {
	"title": "設定", "sound": "聲音", "picture": "畫面", "help": "輔助", "shake_head": "震動與閃光", "change": "調整", "keys": "按鍵設定", "on": "開", "off": "關", "hold": "按住", "tap": "按一下",
	"vol_master": "主音量", "vol_music": "音樂", "vol_sfx": "音效", "vol_ambient": "環境音", "vol_voice": "人聲", "fullscreen": "全螢幕",
	"shake": "畫面震動", "flash": "閃光強度", "captions": "聲音字幕", "sound_icons": "聲音方向圖示", "toggle_grab": "推拉東西", "toggle_run": "跑步", "toggle_sneak": "潛行",
}
## One line about the row under the cursor.
const SET_NOTE := {
	"vol_master": "全部聲音一起調", "vol_music": "音箱裡的歌，和背景的音樂", "vol_sfx": "腳步、門、罐子這些聲音", "vol_ambient": "雨、風、遠處的人聲",
	"vol_voice": "說話和廣播", "shake": "調到 0，畫面就不會晃", "flash": "閃電和燈光閃爍，怕閃可以調低", "fullscreen": "視窗和全螢幕切換",
	"captions": "把聽得到的聲音寫出來，不開喇叭也能玩", "sound_icons": "用圖示和箭頭標出聲音的方向", "toggle_grab": "推音箱、桌子和推車的時候",
	"toggle_run": "改成按一下就一直跑", "toggle_sneak": "改成按一下就一直蹲低", "keys": "換成你習慣的按鍵", "back": "",
}
const KEYSET := {
	"title": "按鍵設定", "wait": "請按新的按鍵", "cancel": "Esc 取消", "reset": "全部改回預設", "reset_done": "按鍵都改回預設了",
	"taken": "「{0}」原本是{1}，兩個對調，{1}變成「{2}」", "done": "{0}改成「{1}」了", "same": "{0}還是「{1}」",
	"locked": "沒有改。「{0}」要留給暫停用", "hint": "選一個動作，再按新的按鍵",
}
const ACTION := [
	["move_up", "往上走"], ["move_down", "往下走"], ["move_left", "往左走"], ["move_right", "往右走"], ["run", "跑"], ["sneak", "潛行"],
	["use", "互動、推拉"], ["next_target", "換目標"], ["strike", "攻擊"], ["shove", "推開"], ["throw", "投擲"], ["bag", "背包"], ["heal", "包紮"],
	["drop", "放下"], ["rotate", "桌子轉向"],
	["call", "呼叫同伴"], ["remote", "遙控音箱"], ["volume_up", "音量調大"], ["volume_down", "音量調小"], ["book", "點名簿"], ["map", "校園地圖"], ["tasks", "任務"], ["pause", "暫停"],
	["quick_save", "快速存檔"], ["hurry", "快轉空檔"],
]
const OTHER_ACTION := "別的功能"

# --- talking face to face ----------------------------------------------------------------------------------------
## How somebody is called before the player knows their name (UiFacts.called), or before Lines.NAMES does.
const WHO := {
	"guard": "林伯", "girl": "黃外套女生", "zhe": "阿哲", "stu_a": "短髮女生", "stu_b": "眼鏡男生", "stu_c": "辮子女生", "voice": "門後的聲音", "suit": "西裝男人",
}
const SOMEBODY := "有人"
const SOMETHING := "東西"
const USE_ANY := "動手"
const TALK := {"go": "Enter", "fast": "按住快轉"}
const SCENE := {"hurry": "按住 {use} 快轉"}
const LOOK := {"stop": "{use} 離開窗邊", "view": "窗外是{0}"}

# --- picking a lock -----------------------------------------------------------------------------------------------
const LOCK := {"left": "剩 {0} 支", "set": "開了一道", "miss": "沒對準", "broke": "工具斷了", "open": "打開了", "none": "開鎖工具用完了"}

# --- the campus map -------------------------------------------------------------------------------------------------
const MAP := {
	"east": ["", "宿舍區 →", "新校區 →"], "west": ["← 校園", "← 宿舍區", ""], "cellar": "地下", "no_cellar": "這裡沒有地下室", "down": "在地下室",
	"title": "校園地圖", "floor": "{0} 樓", "you": "你在{0}", "beside": "{0}附近", "goal": "現在：", "home": "基地",
	"people": "同伴最後的消息", "with": "在你旁邊", "legend": "記號", "ring": "現在的目標", "tick": "翻過了", "lock": "試過，鎖著", "stairs": "樓梯", "door": "門",
	"searched": "翻過 {0}／{1} 處", "rooms": "這層有", "shut": "鎖著：{0}", "here": "{0}最後在這裡", "single": "這裡沒有 {0} 樓", "near": "看近一點", "far": "看全部",
	"move": "移動", "pick": "選地方", "level": "樓層", "close": "收起來", "up": "在 {0} 樓", "bed": "把嬰兒放這裡",
}
## Shorter names for a small sketch.
const MAP_TINY := {"health": "健康"}          ## on the small sketch, when the house next door has a name as well
const MAP_SHORT := {
	"teach": "教學大樓", "union": "活動中心", "biz": "商學院", "ee": "電學大樓", "lib": "圖書館", "sport": "體育中心", "old": "舊校區", "stadium": "大操場",
	"avenue": "向陽大道", "pond": "荷花池", "main_gate": "正門", "dorm": "洛克齋",
	"ducks": "鴨寮", "pool": "游泳館", "nteach": "新教學樓", "sci": "生科館", "health": "健康中心", "common": "共同大樓", "snack": "小吃部", "lit": "文學院",
	"glass1": "溫室 1", "glass2": "溫室 2", "lake": "鴨母池", "bell_way": "鐘大道", "farm": "實驗田",
}
## What there is to say about a place that has no rooms.
const MAP_WHAT := {
	"lake": "池邊水淺，走得過去，但是走不快。兩座橋通到湖心亭。", "bell_way": "點名鐘在路中間。", "farm": "玉米田裡蹲下，外面看不到人。",
	"glass1": "一間大溫室，兩排苗床。", "glass2": "一間大溫室，兩排苗床。", "ducks": "養鴨的小屋。",
	"stadium": "", "pond": "", "avenue": "", "main_gate": "",
}

## Things and recipes that Lines may not describe yet.
const ITEM_MORE := {
	"pick": ["開鎖鐵絲", "撬開置物櫃和上鎖的門。太急會折斷。"], "plate": ["硬塑膠板", "從運動用品拆下來的，只能拿來做護具。"],
}
const MAKE_MORE := {
	"pad": ["運動護具", "塑膠板綁上布條，擋得住兩口。"], "pick": ["開鎖鐵絲", "把零件磨細。"],
}
const CREDITS := {
	"title": "關於",
	"text": [
		"《明天還要點名》測試版。程式、美術、音樂與文字都是這個專案自己做的。",
		"無比強洛克大學、校慶和所有人物都是虛構的。",
		"遊戲引擎：Godot Engine，MIT 授權。",
		"介面字型：俐方體11號（Cubic 11），ACh 與貢獻者，衍生自 M+ BITMAP FONTS，可自由使用、修改與散布。",
		"手寫字型：芫荽（Iansui）1.012，But Ko 與 Fontworks，SIL Open Font License 1.1。",
	],
	"licence": "Godot 授權全文",
}
const DOWN := {
	"title": "你倒在{0}", "text": "眼前黑了一下，地板很冰。", "text2": "點名簿還抱在手上，名字都還在。",
	"load": "讀取進度", "again": "重新佈置", "title_screen": "標題", "again_note": "回到 16:06，同一個下午",
	"load_none": "沒有可以讀的紀錄",
	"to_first": "回到停電前", "to_dawn": "回到早上", "to_dusk": "回到天黑前",
	"first_note": "{0}，校門剛出事", "dawn_note": "{0}，還有一整天可以準備", "dusk_note": "{0}，天快黑了",
}


static func fill(s: String, a: Variant = "", b: Variant = "", c: Variant = "") -> String:
	return s.replace("{0}", str(a)).replace("{1}", str(b)).replace("{2}", str(c))


static func act(key: String, arg: Variant = "") -> String:
	## A prompt that Lines does not know must not show its key.
	return Lines.act(key, arg) if Lines.ACT.has(key) else USE_ANY


static func name_of(id: String) -> String:
	return Lines.NAMES.get(id, WHO.get(id, SOMEBODY))


static func item(kind: String) -> Array:
	## [name, one line about it]
	return Lines.ITEM.get(kind, ITEM_MORE.get(kind, [SOMETHING, ""]))


static func plan_name(what: String) -> String:
	## Title of a line on the blackboard, for news about it. Empty when it is not one.
	if Lines.NAMES.has(what):
		return fill(PLAN.find, name_of(what))
	return Lines.PLAN.get(what, PLAN.get(what, ""))


static func make(id: String) -> Array:
	return Lines.MAKE.get(id, MAKE_MORE.get(id, item(id)))


static func count(n: int) -> String:
	return COUNT[n] if n >= 0 and n < COUNT.size() else str(n)
