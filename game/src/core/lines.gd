class_name Lines
extends RefCounted
## Every word the player reads. Keys are stable, text is Traditional Chinese (Taiwan).
## {0} is filled in by the caller.

const NAMES := {"cen": "李晨恩", "you": "李幹機", "man": "大西瓜", "player": "雪諾", "yang": "揚塵家", "huang": "黃羌登", "qian": "千咚咚", "wei": "阿偉", "su": "蘇同學", "zhan": "老詹", "liao": "料子嫌", "ke": "科承佑", "niao": "尿沐風", "jiahao": "嘉豪", "manga": "漫畫通", "believer": "發傳單的人", "warden": "舍監", "teacher": "班導", "yandere": "常幫忙的同學", "magician": "魔術社社長", "net_head": "棕熊", "dance_head": "熱舞社社長", "go_head": "圍棋社社長", "chess_head": "象棋社社長", "cheer": "啦啦隊隊長", "runner_head": "田徑隊隊長", "seven": "七號", "caller": "司儀", "washer": "洗手的人", "viewer": "看電視的同學", "sick206": "發燒的同學", "guard_day": "警衛", "pa": "校園廣播", "guard": "林伯", "girl": "黃外套女生", "zhe": "阿哲", "stu_a": "阿妤", "stu_b": "阿凱", "stu_c": "小昀", "voice": "門後的聲音", "suit": "許先生"}

const SAY := {
	"far_home": "從新校區走回教室要兩分鐘。想在天黑前到，差不多該走了。", "far_run": "再不走就來不及了。用跑的。",
	"door_worn": "教室的門被撞鬆了。天黑前要釘木板，或用桌子擋住。",
	# --- 揚塵家 signs when somebody can see it, and writes a message when nobody can ---
	"yang_arrived": "（敲兩下桌子：到。）", "yang_home": "（比了比教室的方向，點頭。）", "yang_hurt": "（甩開那隻手，退了兩步。）", "yang_flee": "（訊息）有人追我。我先躲。",
	"yang_down": "（訊息）我倒了。你看得到我嗎。", "yang_fading": "（訊息）我還在看你有沒有來。", "yang_up": "（抓住你的手站起來，比了個謝謝。）", "yang_found": "（從暗處對你揮手。）",
	"yang_fetched": "（跟上來，走在看得到你的地方。）", "yang_hungry": "（指指你的肚子，再指指電鍋。）", "yang_late": "（敲兩下桌子。補到。）", "yang_side": "（訊息）前門有人。我走側門。",
	"yang_dusk": "（指著窗外：天要黑了。）", "yang_wave": "（把手貼在地板上。……很多人在跑。）", "yang_over": "（手離開地板，搖搖頭：走了。）", "yang_hold": "（已經用肩膀頂住門了。）",
	"yang_baby": "（你們全部轉頭了。他順著看過去：嬰兒？）", "yang_baby_home": "（伸手接過去，把嬰兒的手放在自己臉上。）",
	"yang_talk0": "（指指人群：左邊那幾個人，一直往校門看。）", "yang_talk1": "（寫在手機上：音響開多大聲？地板在震。）", "yang_talk2": "（寫：今天大家笑得很用力。）",
	"yang_seat0": "（寫：你睡，我看門。我不怕吵。）", "yang_seat1": "（寫：他們聽聲音，我看他們。公平。）",
	"yang_dawn0": "（寫：今天走哪邊？我走前面，你看我的手。）", "yang_dawn1": "（遞給你一張紙，畫著昨晚他們站過的位置。）",
	"yang_met": "（拍拍胸口，指指你：一起。）",
	"yang_lost_you": "（訊息）看不到你了。我在原地等。", "yang_coming": "（訊息）我看到你往哪走了，等我一下。", "yang_at_door": "（從門上的玻璃看到你們，伸手開門。）", "yang_holding": "（訊息）前面有人，我等一下再過。",
	"yang_blocked_table": "（訊息）桌子擋著，我過不去。", "yang_blocked_board": "（訊息）門釘死了，我過不去。", "yang_blocked_sick": "（訊息）路上有他們，我繞一下。", "yang_blocked_way": "（訊息）這邊走不通。",
	# --- afternoon ---
	"cen_intro": "音箱交給你推。電源有兩個，舞台前一個，中庭一個，你挑。",
	"cen_wheel": "不急，慢慢推。",
	"cen_at_a": "舞台前面。整個操場都聽得到。",
	"cen_at_b": "中庭好，離走廊近，收工少搬一段。",
	"cen_test": "放一小段就好，試個音。",
	"cen_gate": "你剛剛有聽到嗎？校門那邊有怪聲。",
	"cen_strange": "那個聲音又來了，在校門口。你離得近的話，幫我看一下。",
	"cen_board": "收攤前還來得及做兩件事。值班表在舞台左邊。",
	"cen_early_ok": "真的？那我先回教室。線收好了，音箱交給你。",
	"cen_talk0": "麥克風線要繞八字，下次拉才不會打結。",
	"cen_talk1": "這首我寫的。副歌很大聲，先跟你說。",
	"cen_talk2": "社長說繞得漂亮沒有用。我覺得有用。",
	"cen_closing": "我把麥克風線收完就回去。",
	"cen_siren": "剛剛那聲尖叫…不是表演吧？",
	"you_bell": "有人按了火警鈴。哪裡失火了？",
	"cen_baby": "…你有聽到嗎？那是嬰兒。", "you_baby": "那是…嬰兒在哭？", "man_baby": "有小孩…有小孩在外面…",
	"baby_quiet": "……哭聲停了。", "baby_hold": "沒事。沒事。…我們慢慢走。", "suit_look": "嬰兒車…是他推出來的。",
	"man_baby_home": "給我。我會抱。…他好小。", "you_baby_home": "先放這裡。他沒有受傷，只是累了。", "cen_baby_home": "他不哭了耶。…你好厲害。",
	"man_suit": "就是他。車是他推出去的，我看到了。",
	"you_talk0": "今天擦傷六個，全部是套圈圈來的。",
	"you_talk1": "紗布的包裝紙拿來摺紙鶴剛剛好。別笑。",
	"you_talk2": "第七隻了。摺到一千隻要多少傷患啊。",
	"you_power": "插這裡充電就好。上次跳電，冰箱裡的藥全部報銷。",
	"you_going": "不要站起來，我過去。",
	"you_got_her": "靠著我，保健室不遠。",
	"man_talk0": "餐券一張都不能少，我數過三次了。",
	"man_talk1": "菠蘿麵包留了一個給你，壓扁的那個。",
	"man_talk2": "明天的酵母我養在宿舍，牠叫阿發。",
	"man_tables": "要搬桌子？等我，餐券先收起來。",
	"man_ankle": "啊，腳。…沒事，餐券沒掉。",
	"pa_ghost0": "……點名……還沒到的同學……請回答……", "pa_ghost1": "……今天……沒有放學……", "pa_ghost2": "……一年……二年……都到了……只差你……",
	"announce_close": "校慶活動提前結束，請各位來賓由公車站方向離場。",
	# --- night, over the radio or in person ---
	"you_gate": "校門倒了！先躲著，等他們過去！",
	"you_trapped": "有東西在抓保健室的門。大西瓜走不了，我不會丟下他。",
	"you_need_cart": "器材庫是不是有一台推車？",
	"cen_battery": "音箱裡有顆電池，滿的。整首歌剛好三十秒。",
	"cen_home_wait": "我在教室，門關著。你們回來我再開。",
	"cen_dont_chorus": "先別放副歌。我還在拆麥克風。",
	"cen_hides": "他們過來了，我先躲。你別往這邊走。",
	"cen_packed": "線收好了。我躲在音箱附近，等你來。",
	"cen_found": "噓。這邊。",
	"cen_fetched": "走吧。線我揹著，不重。",
	"cen_leaves_cable": "好啦，剩下的不收了。",
	"cen_coming": "來了。",
	"cen_home": "我先回教室。",
	"cen_arrived": "李晨恩，到。",
	"cen_hurt": "放手！",
	"cen_flee": "不行，我先躲起來！",
	"cen_welcome": "快進來，門帶上。",
	"cen_down": "手…動不了。你在哪？",
	"cen_fading": "那首歌，最後一小節…",
	"cen_up": "再一下就要換你幫我收線了。",
	"cen_hungry": "電鍋旁邊有泡麵，冷罐頭也有。先吃一點。",
	"cen_seat0": "坐一下。你一直站著，我也會緊張。",
	"cen_seat1": "我剛剛把線又繞了一次。手比較不會抖。",
	"you_wont_leave": "大西瓜還在這裡，我不能走。",
	"you_wrapped": "固定好了，可以扶著走了。",
	"you_comes": "我跟在旁邊。你累了換我推。",
	"you_comes_foot": "我走後面，看著他的腳。",
	"you_push": "我來推，直接回教室。",
	"you_along": "你走前面，我推著跟上。",
	"you_side": "前門外面有人。走側門。",
	"you_tend": "讓我來，你看著門。",
	"you_down": "…被咬了。我站不起來。",
	"you_fading": "叫大西瓜…不要自己走。",
	"you_up": "沒事。我知道怎麼包。",
	"you_hungry": "你臉色很差。電鍋旁邊有東西，先吃。",
	"you_holds_cart": "前面有人，等他們過去。",
	"you_home": "好，教室見。",
	"you_arrived": "李幹機，到。",
	"you_found": "是我們。大西瓜也在。",
	"you_fetched": "外面現在怎麼樣？",
	"you_flee": "退後，先躲！",
	"you_hurt": "沒事，沒咬到。",
	"you_quiet": "門外安靜了。他們走了？",
	"you_back": "又有東西在抓門。",
	"you_crack": "門板裂了一條縫。",
	"you_evac": "門撐不住了。我帶大西瓜走側門，去器材庫躲。",
	"you_knock_ok": "等一下，我開門。",
	"you_knock_no": "外面還有東西，先不要敲。",
	"you_bandaged": "手伸過來。…好了，先不要碰水。",
	"you_seat0": "先坐下，讓我看看你的手。",
	"you_seat1": "紙鶴剩三隻，其他的應該泡水了。",
	"man_side": "前面有人，我走側門。",
	"man_down": "…起不來了。餐券掉了一地。",
	"man_fading": "你還在嗎？…我有點冷。",
	"man_up": "我就說我可以。…扶一下。",
	"man_hungry": "是你肚子在叫，還是阿發？去吃點東西啦。",
	"man_ride": "我抓緊了。餐券也抓緊了。",
	"man_lean": "慢慢來，我可以。",
	"man_grabbed": "他抓到我袖子了！",
	"man_grabbed2": "再一下我會掉下去！",
	"man_home": "我自己扶著牆走，沒問題。",
	"man_arrived": "大西瓜，到。餐券一張沒少。",
	"man_found": "我在這裡，小聲一點。",
	"man_fetched": "我就知道會有人來。",
	"man_flee": "我先爬到旁邊！",
	"man_hurt": "不要拉我！",
	"man_seat0": "腳不痛了。騙你的，還是很痛。",
	"man_seat1": "合作社左邊架子最上層有麵包，我藏的。",
	"hungry": "肚子叫了。…從中午到現在，什麼都沒吃。",
	"at_door": "是你們。等一下，我開門。",
	"holding": "前面有人，我等一下再過。",
	"blocked_table": "桌子擋著，我過不去。",
	"blocked_board": "門釘死了，我過不去。",
	"blocked_sick": "路上有他們，我繞一下。",
	"blocked_way": "這邊走不通。",
	"lost_you": "我跟丟了，先待在這裡。",
	"locked_key": "鎖著，要鑰匙。", "locked_chain": "鐵鍊纏死了，這裡出不去。", "need_pick": "要有開鎖工具。零件可以磨一支。", "boarded": "從裡面釘死了。",
	"bell_tied": "繩子捲上去打結了。今天敲過了。", "card_dead": "門禁沒有電。要有電池，剩一點也可以。大教室樓上的放映室應該有備用的。", "bell_day": "校慶敲這個，會被廣播點名。", "bell_siren": "現在敲，只會讓更多人往這裡跑。", "bus_gone": "校車都開走了，外面上了鎖。",
	"meal_cen": "泡麵加蛋，校慶限定。",
	"meal_you": "吃慢一點，燙。",
	"meal_man": "等我，我有帶吐司邊。",
	# --- morning ---
	"cen_dawn0": "分區廣播修好了，只夠叫一次。喇叭你挑。",
	"cen_dawn1": "最後一小節我還沒彈完。等外面安靜了再彈。",
	"cen_dawn2": "天亮以後他們追不遠，跑一段就會縮回去。",
	"you_dawn0": "出門前先看一下背包，繃帶帶了沒？",
	"you_dawn1": "睡得好嗎？你講夢話，一直在點名。",
	"you_dawn2": "他們怕太陽。被追就跑，不要停下來跟他們推。",
	"man_dawn0": "鑰匙拿了嗎？後門出去往下走，就是合作社側門。",
	"man_key": "合作社側門的鑰匙給你。後門出去往下走就到。",
	"man_dawn1": "阿發還在宿舍。牠很會發，撐得住。",
	"man_dawn2": "白天他們都躲在有遮的地方。走中間，曬太陽。",
	"cen_late": "…我是不是錯過點名了？",
	"you_late": "補點一下。李幹機，到。",
	"man_late": "大西瓜，補到。早餐有留我的嗎？",
	# --- the second day and after ---
	"cen_dusk": "太陽快下去了。門要關了，不要待在外面。", "you_dusk": "快天黑了。外面的事先放著，不要硬撐。", "man_dusk": "天要黑了！先吃飯，拜託。",
	"cen_wave": "外面有腳步聲…很多。都不要出聲。", "you_wave": "他們往這邊來了。退離門邊。", "man_wave": "你聽，好多人在走路。",
	"cen_over": "走了。先不要開燈。", "you_over": "他們散了。有沒有人受傷？", "man_over": "走掉了…我剛剛都不敢呼吸。",
	"cen_hold": "我頂這邊！", "you_hold": "讓開一點，我來頂。", "man_hold": "我也來推！",
	"net_radio": "有人嗎？我是資訊社的棕熊，被鎖在電學大樓二樓機房。會講話的回我一聲。", "net_done_radio": "通了！別的學校有人在回。救援隊第四天天亮到正門。",
	"net_part1": "過三分之一了！門關好！", "net_part2": "快好了，再撐一下！", "net_call": "收到，那一棟要響了。",
	"jiahao_after_t": "……我還在。門也還在。", "jiahao_after_k": "剛剛那個，有人錄到嗎？",
	"zhe_away": "走開…不要敲。拜託不要敲。",
}

## Prompt next to the use key.
const ACT := {
	"fetch_yang": "叫揚塵家出來", "follow_yang": "請揚塵家跟上", "wait_yang": "請揚塵家在這裡等", "clue_yang": "看揚塵家的空位",
	"eve_book": "拿起點名簿", "eve_bed": "躺下睡覺", "eve_look": "看清楚", "talk_yang": "跟揚塵家說話",
	"push_speaker": "推音箱", "take_battery": "取下電池（{0} 秒）", "load_battery": "裝上電池（{0} 秒）",
	"push_cart": "推車", "unload": "扶大西瓜下車", "take_cargo_battery": "拿起電池", "take_cargo_crate": "搬起補給箱",
	"load_cargo_battery": "電池放上推車", "load_cargo_crate": "補給箱放上推車", "push_table": "搬折桌",
	"pick_can": "撿起空罐", "pick_kit": "撿起護理包", "pick_battery": "拿起電池（{0} 秒）", "pick_crate": "搬起補給箱",
	"pick_mop": "拿起拖把", "pick_bat": "拿起鋁棒", "pick_spike": "拿起釘棒", "pick_spear": "拿起長柄刀", "pick_pole": "拿起救生長竿", "pick_yam": "撿起番薯", "pick_alcohol": "撿起酒精（{0}）",
	"yam": "挖番薯", "card": "用電池打開門禁（{0} 秒電）", "card_dead": "門禁沒有電", "cold_log": "看門邊的紀錄", "duty_torn": "看牆上的值班表", "prof_phone": "看桌上的電話", "pick_sleeve": "撿起護臂", "pick_pad": "撿起護具",
	"pick_pack": "撿起登山背包", "pick_cloth": "撿起布條（{0}）", "pick_tape": "撿起膠帶（{0}）", "pick_wood": "撿起木條（{0}）", "pick_scrap": "撿起零件（{0}）",
	"pick_bandage": "撿起繃帶", "pick_ring": "撿起鬧鐘罐", "pick_bread": "撿起麵包", "search": "翻找", "tear": "撕床單", "revive": "扶起{0}",
	"early": "請李晨恩提早交班", "talk_cen": "跟李晨恩說話", "talk_you": "欸欸李幹機", "talk_man": "跟大西瓜說話",
	"fetch_cen": "叫李晨恩出來", "fetch_you": "叫李幹機出來", "fetch_man": "扶大西瓜出來",
	"board": "扶大西瓜上車", "support": "扶著大西瓜走", "you_push": "請李幹機直接推回教室", "you_along": "請李幹機推著車跟你走",
	"follow_cen": "請李晨恩跟上", "follow_you": "請李幹機跟上", "follow_man": "請大西瓜跟上",
	"wait_cen": "請李晨恩在這裡等", "wait_you": "請李幹機在這裡等", "wait_man": "讓大西瓜在這裡等",
	"bell": "敲點名鐘", "bell_tied": "點名鐘", "drape_open": "拉開布簾", "drape_shut": "拉上布簾", "roller_open": "推起鐵捲門（很吵）", "roller_shut": "拉下鐵捲門（很吵）",
	"shut": "關門", "shut_after": "進去順手關門", "shut_soon": "門會帶上", "open": "開門", "brace": "頂住門", "unlatch": "拉開門閂", "knock": "敲門", "unlock": "用鑰匙開門", "locked": "鎖住了", "pry": "拆下木板", "boarded": "釘死了",
	"duty": "看值班表", "clinic_plug": "電池接上保健室插座", "clinic_pull": "拔下電池（{0} 秒）",
	"strip_plug": "電池接上延長線（{0} 秒）", "strip_pull": "拔下電池（{0} 秒）",
	"cook": "煮一鍋熱食（用掉 {0} 秒電）", "eat": "吃熱食", "cold": "吃冷罐頭", "lamp_on": "開燈看守門口", "lamp_off": "關燈省電",
	"sleep": "熄燈，等天亮", "sleep_away": "熄燈，等天亮（{0} 人還在外面）", "sleep_no": "現在還不能休息", "bandage": "讓李幹機包紮", "heal": "包紮傷口",
	"roll": "開始點名", "clue_cen": "看李晨恩的空位", "clue_you": "看李幹機的空位", "clue_man": "看大西瓜的空位",
	"breakfast": "吃早餐", "plan": "看今天的黑板", "intercom": "用分區廣播", "net_key": "翻抽屜", "supplies": "搬補給箱",
	"pick_plate": "撿起護片（{0}）", "pick_pick": "撿起開鎖工具（{0}）", "pick_lock": "撬開置物櫃（{0} 道鎖）", "need_pick": "置物櫃鎖著", "pick_door": "撬開門鎖（{0} 道鎖）",
	"ext": "拿滅火器", "pick_ext": "撿起滅火器", "baby_take": "抱起嬰兒", "baby_lay": "把嬰兒放下", "baby_soothe": "哄嬰兒",
	"stairs_up": "上樓", "stairs_down": "下樓", "look_out": "往窗外看", "stash": "把材料收進箱子（{0}）", "wait_dark": "休息，等天黑", "pal_wait": "先在這裡等我", "pal_go": "走，跟我來", "notes": "撿起筆記本", "chat": "搭話",
	"meet_guard": "跟林伯說話", "meet_zhe": "跟阿哲說話", "meet_stu_a": "跟阿妤說話", "meet_stu_b": "跟阿凱說話", "meet_stu_c": "跟小昀說話",
}

const GOAL := {
	"help_yang": "揚塵家倒下了，去扶他起來", "find_yang": "去找揚塵家",
	"race_wait": "站到跑道上，等黃隊跑過來交棒", "race_run": "沿著跑道跑到對面，交給七號",
	"eve_book": "點名簿忘在地下室影印室，下去拿", "eve_bed": "回三樓 306 室睡覺", "eve_night": "聽聽外面是什麼聲音", "eve_out": "天亮了，走出宿舍往校園去",
	"place": "把音箱推到舞台前或中庭的插座", "test": "按 {remote} 試音", "tasks": "收攤前還能做 {0} 件事", "closing": "校慶收攤中",
	"rescue": "把同學帶回基地教室", "go_base": "回基地教室", "hold": "關好門，到睡墊躺下等天亮", "hold_missing": "還有人沒回來，也可以先躺下等天亮",
	"roll": "到黑板前點名", "eat": "你的位子上有早餐", "plan": "看黑板，決定今天做什麼",
	"help_cen": "李晨恩倒下了，去扶他起來", "help_you": "李幹機倒下了，去扶他起來", "help_man": "大西瓜倒下了，去扶他起來",
	"supplies": "把合作社的補給箱搬回教室", "find_cen": "去找李晨恩", "find_you": "去找李幹機", "find_man": "去找大西瓜",
	"look_gate": "東校門有怪聲，過去看看", "panic": "快跑，離校門遠一點", "gear": "去體育中心更衣室撬置物櫃，找護片", "lab": "去電學大樓 2 樓看看那盞燈", "pals": "去健身房和音樂教室，把朋友接回來", "pals_qian": "去音樂教室，把千咚咚接回來", "pals_huang": "去健身房，把黃羌登接回來", "net_run": "頂住機房的門，等它連上", "net_tell": "過去看棕熊的螢幕", "net": "去電學大樓 2 樓的機房找棕熊",
	"pharm": "去健康中心，找藥房的鑰匙", "pharm_in": "打開藥房，找藥帶回去", "sci": "去生命科學館，看誰來過冷藏室", "sci_duty": "去生科系辦公室，看牆上的值班表", "bell": "去鐘大道敲點名鐘，把他們叫到鐘下",
	"door": "把教室的門釘牢或擋住", "rest": "到睡墊躺下等天黑", "free": "看黑板，還可以再選一件事", "dusk": "快天黑了，回教室關門",
	"wave": "守住教室的門，別出聲", "hold_later": "把門關好，他們晚上會來", "hold_done": "守住了，到睡墊躺下等天亮", "go_sleep": "他們散開了，小心走回教室躺下",
}

const WHY := {
	"no_socket": "音箱還沒接電", "no_battery": "音箱裡沒有電池", "dead": "電池沒電了",
	"soon": "還靜不下來", "door": "兩扇門要先關好或擋住", "danger": "他們就在附近", "inside": "教室裡還有一個感染者",
	"full": "背包滿了", "crate": "雙手抱著箱子，拿不了別的", "bag": "背包滿了", "empty": "背包裡沒有可以丟的東西", "no_room": "轉不過去",
	"mate": "還有人倒在地上", "well": "沒有受傷", "no_dressing": "沒有繃帶，也沒有護理包",
	"wave": "他們還在往這邊來", "dusk": "天快黑了", "self": "", "wheels": "推著東西上不了樓梯", "mats": "材料不夠", "no_weapon": "手上沒有武器", "whole": "武器還很好，不用修", "no_door": "要站在關好的教室門邊",
	"baby": "雙手抱著嬰兒", "no_points": "還沒有點數，升級才有", "mastered": "已經學到頂了",
}

## Things in the bag: [name, one line about it].
const ITEM := {
	"can": ["空罐", "丟出去，附近的感染者會過去看。"], "ring": ["鬧鐘罐", "落地之後會響八秒，引來更多。"],
	"boom": ["熱舞社的音響", "很重，丟不遠。落地後放二十幾秒的歌，附近的都會過去。只有一次。"], "mega": ["擴音筒", "對準要他們去的地方喊。電池快沒了，換過的能多喊一次。"], "flash": ["閃光紙", "丟到他們腳邊，靠近的會有三秒看不見。"],
	"kit": ["護理包", "傷口全部恢復，也能把倒下的人完全救起來。"], "bandage": ["繃帶", "恢復一格血，扶人起來也比較快。"],
	"battery": ["電池", "音箱、檯燈和電鍋都靠它。"], "crate": ["補給箱", "要用兩隻手抱。"], "bread": ["麵包", "壓扁了，還能吃。"],
	"mop": ["拖把", "打得到，但打不痛。容易斷。"], "bat": ["鋁棒", "結實。揮起來很吵。"],
	"ext": ["滅火器", "按住攻擊鍵噴。能滅火，也能噴得他們看不見。"],
	"spike": ["釘棒", "打得最重，動作慢一點。"], "spear": ["長柄刀", "刺得遠，也最安靜。"],
	"pole": ["救生長竿", "伸得最遠，把人推得最開。打不太痛。"], "yam": ["番薯", "生的也能吃，沒有麵包飽。"], "alcohol": ["酒精", "材料。加兩塊布可以做護理包。"],
	"sleeve": ["護臂", "擋得住一口。"], "pad": ["運動護具", "擋得住兩口。"], "pack": ["登山背包", "多六格空間。"],
	"cloth": ["布條", "材料。"], "tape": ["膠帶", "材料。"], "wood": ["木條", "材料。"], "scrap": ["零件", "材料。釘子、鐵片、發條。"],
	"plate": ["護片", "護膝、鍋蓋這類硬殼，只能拿來做護具。"], "pick": ["開鎖工具", "撬鎖用，失手三次就斷。"],
}
const MAKE := {
	"bandage": ["繃帶", "恢復一格血。"], "kit": ["護理包", "傷口全部恢復。酒精在健康中心和實驗室。"], "ring": ["鬧鐘罐", "丟出去會響八秒。"], "sleeve": ["護臂", "擋得住一口。"],
	"pick": ["開鎖工具", "一次做兩支，撬置物櫃和門鎖。"], "pad": ["運動護具", "擋得住兩口。護片在體育中心。"],
	"spear": ["長柄刀", "拖把加上刀片，刺得遠。"], "spike": ["釘棒", "打得最重。"], "mend": ["修理武器", "手上的武器補回一半。"],
	"board": ["釘木板", "站在教室門邊，門會更耐撞。"],
}
const SKILL := {
	"body": ["體能", "體力上限多一截"], "arm": ["力氣", "武器打得更重，也比較省力"],
	"hand": ["手藝", "翻找和製作更快，做的武器更耐用"], "calm": ["沉著", "比較不會被發現，扶人更快"],
}


## Words over somebody's head. A key that ends in a number is one of several to pick from.
const MUTTER := {
	"yang_nod": "（抬頭看你，點點頭。）",
	"tap_n": "（拍你的肩膀，指向上面）", "tap_s": "（拍你的肩膀，指向下面）", "tap_w": "（拍你的肩膀，指向左邊）", "tap_e": "（拍你的肩膀，指向右邊）", "tap_crowd": "（盯著人群。大家突然都往同一邊看。）",
	"what0": "他們在跑什麼？", "what1": "在拍片喔？", "what2": "欸，那邊怎麼了？", "what3": "有明星嗎？", "what4": "是不是失火了？", "what5": "大家在跑，要跟嗎？",
	"run0": "快跑！", "run1": "不要停！", "run2": "他咬人！", "run3": "往側門！", "run4": "不要拍了，走啊！",
	"east0": "廣播說往東邊！", "east1": "東校門，快！", "east2": "跟著廣播走！",
	"met_runner": "那個…會跑。", "met_seven": "他身上有號碼布。七號…校慶跑第一的那個。", "met_seven_ran": "七號。昨天…我把棒子交給他。", "met_wailer": "他在叫…他在叫其他人。", "met_breaker": "那是…吉祥物？…不要讓他靠近門。",
	"baby_look": "他們全部往那邊去了…", "suit0": "不要看我…他們追的是聲音…", "suit1": "我也沒有辦法！", "suit_beg0": "拜託…拜託你…", "suit_beg1": "我知道你們在裡面！", "suit_beg2": "他們來了！開門！",
	"scream0": "啊——！", "scream1": "不要——！", "scream2": "救命——！", "wail0": "不要過來…", "wail1": "為什麼要開門…", "wail2": "媽…",
	"breath0": "……", "breath1": "…走了嗎？", "phone0": "不要響，不要響…", "dark0": "不要開燈…不要開燈…", "can0": "拿一個就好。拿了就回來。", "can1": "今天禮拜幾…？", "lit0": "是…是你嗎？",
	"last0": "…幫我…開門…", "last1": "…還有…人嗎…", "last2": "…到…", "last3": "…我媽…在等我…", "last4": "…不要…推…", "last5": "…好冷…",
	"last6": "…我沒有…被咬…", "last7": "…下一節…哪間…", "last8": "…手機…借我…", "last9": "…等我…一下…", "last10": "…老師…我有來…", "last11": "…好餓…",
	"last12": "…我的號碼牌…幾號…", "last13": "…學長…社團…怎麼走…", "last14": "…不要…關燈…", "last15": "…剛剛…誰咬我…", "last16": "…沒事…只是擦傷…", "last17": "…媽…我晚點…回去…",
	"last18": "…排隊…不要插隊…", "last19": "…找零…三十…", "last20": "…我的鞋子呢…", "last21": "…他還在…後面嗎…", "last22": "…報告…明天交…", "last23": "…打不通…打不通…",
	"last24": "…這裡…哪一棟…", "last25": "…你先走…", "last26": "…不要…丟下我…", "last27": "…幫我拍…一張…", "last28": "…等我…拿外套…", "last29": "…頭…好重…",
	"last30": "…你不要…看我…", "last31": "…燈…亮了嗎…", "last32": "…我認識你…", "last33": "…電梯…壞了…", "last34": "…一二三…木頭人…", "last35": "…快到了…快到了…",
	"door0": "…有人在嗎？", "door1": "我是…隔壁班的。", "door2": "讓我進去…好不好？", "door3": "我知道…你在裡面。", "door4": "開一下，外面好多人。", "door5": "他們走了…可以開了。", "door6": "我同學…在裡面嗎？", "door7": "…拜託。",
	"song_far": "歌傳不到這裡，他們根本沒聽見。", "street_dark": "公車後面…整條街都是。不能再過去了。", "street_day": "他們就是從這條街下來的。先不要出去。",
	"net_panic0": "他們在撞門！他們在撞門！", "net_panic1": "我幫你頂！……我、我幫你加油！", "net_panic2": "左邊！不對，右邊！我不知道！", "net_panic3": "怎麼辦怎麼辦怎麼辦……",
	"pharm_key": "藥房的鑰匙，跟號碼牌綁在一起。", "cold_beeps": "它在叫，因為門開著。關上就不叫了。",
	"net_heard": "這扇門後面，有人在敲鍵盤。", "net_key": "找到了。鑰匙上貼著『不要弄丟』。", "net_wait": "還在連，先不要跟我講話。", "net_shoo": "通了！門外那幾個，我叫別棟的喇叭把他們引走！", "net_off": "不行，我先拔掉！等他們走！",
	"fan_call": "雪諾！等一下！等我！", "fan_rule1": "第一條！不要分開行動！", "fan_rule4": "這邊比較快！第四條，不要回頭看！",
	"jiahao_lead": "大家跟我走！這邊！我是嘉豪！", "jiahao_mirror": "……我是嘉豪。我不怕。我是嘉豪。", "jiahao_come": "你走前面。我負責看後面有沒有人在看我。", "jiahao_home": "你們好，我是嘉豪。",
	"jiahao_hold": "這扇門，今天不開！", "jiahao_shine": "看清楚！我是嘉豪！",
	"huang_come": "走！你看前面，我看後面！", "huang_home": "這扇門不錯。交給我。", "qian_come": "我照你的拍子走。", "qian_home": "這裡的地板，聲音很好。", "qian_drum": "（拉線）咚、咚、咚。往那邊去。",
	"pal_ok": "好，我蹲在這裡。", "pal_hit": "放開！……只咬到袖子！", "pal_run": "你們先走！我回去躲！",
	"go_leaves": "天要黑了，我回圖書館。我怕他一個人。",
	"race_here": "這裡！快點！", "race_sub": "人呢？候補上！", "race_good": "接到了。", "race_track": "要沿著跑道跑，不能切過去。", "race_thanks": "拿到了！", "race_last": "還沒完！看七號！", "race_rest": "先去喝水。等一下還有下一場。",
	"club_fries": "最、最後一根。給你。", "club_watch": "好喔，那幫我們打拍子！", "club_nogo": "嗯，我一直都在。", "club_sore": "喉嚨痛更要練！", "magic_pocket": "口袋裡……是閃光紙。那個魔術師。", "race_pull": "一、二，拉！",
	"race_yell0": "跑啊！跑啊！", "race_yell1": "黃隊加油！", "race_yell2": "那個是我們班的！", "race_yell3": "後面！他在你後面！", "race_yell4": "快到了快到了！", "race_yell5": "衝啊！不要回頭！",
	"race_athlete0": "棒子要從下面遞，不是用丟的。", "race_athlete1": "等一下七號會追過你，不要難過。", "race_athlete2": "水喝太多了，跑起來會咚咚咚。", "race_athlete3": "起跑線在南邊，別站在跑道上喔。",
	"race_tug0": "繩子磨手，借我一雙手套。", "race_tug1": "我們這邊有三個體重破百的，穩了。", "race_tug2": "等黃羌登來，他說他要站最後一個。", "race_tug3": "一喊就往後坐，聽到沒有？",
	"race_cheer0": "再練一次，手要直！", "race_cheer1": "我們喊的不是隊名，是便當店的名字。", "race_cheer2": "紅白紅白，不要拿反。", "race_cheer3": "等下七號過線就丟彩帶。",
	"chat0": "炒麵排超久。", "chat1": "等一下抽獎，你要留嗎？", "chat2": "氣球一個五十，搶錢喔。", "chat3": "我手機剩三趴。", "chat4": "體育館那邊有系際盃。", "chat5": "熱死了，有沒有賣冰？",
	"chat6": "你有看到我的傘嗎？", "chat7": "教學大樓我修過三次課，都在三樓。", "chat8": "圖書館今天居然有開。", "chat9": "晚上會下雨欸。", "chat10": "我阿嬤說要買那個手工皂。", "chat11": "向陽大道上不要站樹下，葉子會掉。",
}
## What the loudspeakers say. calm: the afternoon. wrong: they still think that it is a fire.
const PA := {
	"calm_0": "撿到一支黑色手機的同學，失主在服務台哭。", "calm_1": "套圈圈攤位提醒您，鵝是道具，不能帶走。", "calm_2": "三點半，大操場，系際拔河決賽。",
	"calm_3": "停在消防車道的白色轎車，請盡快移車。", "calm_4": "走失的小朋友在服務台，他說他沒有走失，是媽媽走失。", "calm_5": "四十二週年校慶，謝謝各位學長姊回來。",
	"calm_6": "抽獎券請保留到五點半，頭獎是電風扇。", "calm_7": "大操場的系際接力，黃隊缺一棒。會跑的同學請過去。",
	"race_call_relay": "下一場，系際接力，三隊請就位。", "race_call_tug": "下一場，拔河。繩子在北邊的跑道上。", "race_call_dash": "下一場，一百公尺，請到南邊起跑線。",
	"race_ready": "各就各位。預備——", "race_won_0": "黃隊第一！最後一棒七號，又是七號！", "race_won_1": "藍隊第一！黃隊就差一步！", "race_won_2": "紅隊第一！紅隊等這一天等了三年！",
	"race_dash_7": "七號！今天沒有人追得上七號！", "race_dash_x": "過線了！要看照片才知道是誰！", "race_tug_0": "左邊贏了！右邊的同學請先放開繩子再哭。", "race_tug_1": "右邊贏了！左邊的同學，鞋子撿一下。",
	"race_siren": "槍響了！各隊起跑——咦，現在是哪一場？",
	"wrong_0": "各位來賓請勿驚慌，請往東校門方向疏散。", "wrong_1": "東校門…請往東校門…那邊的人，你們在做什麼？",
}
## Place and time at the start of a scene.
const CAPTION := {
	"gate": "東校門", "pack": "東校門", "t102": "同一時間，教學大樓 102 教室", "showers": "同一時間，體育中心淋浴間", "canteen": "同一時間，學生餐廳廚房", "e201": "同一時間，電學大樓 2 樓",
}
## The blackboard from the second day on.
const PLAN := {
	"find": "去找{0}", "find_note": "最後消息在{0}", "supplies": "搬補給", "supplies_note": "合作社還有一箱，推車載得動", "supplies_done": "已經搬回來了", "supplies_out": "箱子在{0}，還沒搬回來",
	"gear": "做護具", "gear_note": "護片在體育中心更衣室的置物櫃", "gear_done": "已經做好了", "lab": "去看電學大樓的燈", "lab_note": "昨天半夜，2 樓還有一盞燈亮著",
	"lab_done": "裡面的人叫阿哲", "lab_gone": "昨晚那盞燈滅了", "net": "去電學大樓的機房", "net_note": "2 樓，棕熊被鎖在裡面", "net_done": "專線接通了", "pals": "去接走散的朋友", "pals_note": "黃羌登在健身房，千咚咚在音樂教室", "pals_qian": "剩千咚咚，在音樂教室", "pals_huang": "剩黃羌登，在健身房", "pals_done": "兩個都到教室了", "door": "補門", "door_note": "兩扇門都要釘木板，或用桌子擋住", "door_done": "兩扇門都補好了",
	"pharm": "去健康中心找藥", "pharm_note": "宿舍東邊的新校區。藥房鎖著，鑰匙應該在診間", "pharm_half": "鑰匙拿到了。藥房在同一條走廊的最裡面", "pharm_done": "藥拿到了",
	"sci": "去生命科學館查清楚", "sci_note": "都在二樓：冷藏室的紀錄，和系辦公室的值班表", "sci_half": "冷藏室看過了。剩同一層系辦公室的值班表", "sci_done": "兩張紙都看過了",
	"bell": "敲點名鐘", "bell_note": "一天一次。新校區的都會往鐘走，別的地方就空了", "bell_done": "敲過了，明天還可以再敲",
	"rest": "休息，等天黑", "rest_note": "躺在睡墊上等", "end": "回顧這三天", "end_note": "看完還可以繼續留下來",
}


static func say(key: String) -> String:
	return SAY.get(key, key)


static func mutter(key: String) -> String:
	if key.begins_with("life_"):
		return EveLines.life(key.trim_prefix("life_").left(-2), key.right(1).to_int())
	if key.begins_with("own_"):
		return EveLines.own(key.trim_prefix("own_").left(-2), key.right(1).to_int())
	if key.begins_with("sign_"):
		return EveLines.SEEN[key.trim_prefix("sign_")]
	if key.begins_with("eve_"):
		var k := key.trim_prefix("eve_")
		return EveLines.FEW[k] if EveLines.FEW.has(k) else EveLines.MORNING[k.trim_prefix("m").to_int()]
	return MUTTER.get(key, SAY.get(key, key))        # some are heard on the radio as well


static func pa(key: String) -> String:
	return PA.get(key, key)


static func caption(key: String) -> String:
	return CAPTION.get(key, key)


static func count(prefix: String) -> int:
	var n := 0
	while SAY.has(prefix + str(n)):
		n += 1
	return n


static func act(key: String, arg: Variant = "") -> String:
	return String(ACT.get(key, key)).replace("{0}", str(arg))


static func clock(minutes: float) -> String:
	var m := int(minutes)
	return "%02d:%02d" % [m / 60 % 24, m % 60]
