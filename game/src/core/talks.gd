class_name Talks
extends RefCounted
## Conversations for the box with the portraits. One entry is a list of [who, mood, text]; mood is calm, tense or glad
## and picks the portrait. ASK holds what the player can answer at the end: [text, pick].

const T := {
	# --- the festival ---
	"start": [
		["cen", "glad", "你來得剛好。音箱要推去哪裡，你決定。"],
		["cen", "calm", "插座有兩個，一個在舞台前面，一個在中庭。"],
		["player", "calm", "左邊那顆輪子還是歪的？"],
		["cen", "glad", "從大一歪到現在。轉彎慢一點就好。"],
	],
	"guard_day": [
		["guard", "glad", "同學，今天人很多喔。車都停到外面馬路去了。"],
		["player", "calm", "林伯，你要站到幾點？"],
		["guard", "calm", "站到最後一個人走啊。你們收完也早點回去，這兩天外面怪怪的。"],
	],
	"stu_day": [
		["stu_b", "calm", "你有看到我們班的氣球嗎？全部飛走了。"],
		["stu_a", "glad", "他綁的。"],
		["stu_c", "calm", "收完要在這裡等教官點名，才可以走。"],
	],
	"zhe_day": [
		["zhe", "tense", "不要碰那條線。…謝謝。"],
		["player", "calm", "校慶你還在做實驗？"],
		["zhe", "calm", "口試在下禮拜。你們外面放什麼歌，我這裡都聽得到。"],
	],
	"strange": [
		["cen", "tense", "那個聲音又來了。你聽，校門那邊。"],
		["player", "calm", "活動不是結束了？"],
		["cen", "calm", "林伯應該在。你先過去看一下，我等等就到。"],
	],
	# --- scenes ---
	"gate_talk": [
		["guard", "calm", "同學，活動結束了喔。"],
		["girl", "tense", "……冷。"],
		["guard", "tense", "妳手怎麼了，都是血。等一下，我開門，帶妳去保健室。"],
	],
	"t102_talk": [
		["stu_b", "tense", "有人在敲門。"],
		["stu_c", "tense", "不要開。你又不知道是誰。"],
		["stu_a", "calm", "會敲門的，應該是人吧。"],
		["stu_b", "calm", "教官說會來帶我們。我開一條縫就好。"],
	],
	"stu_night": [
		["stu_c", "tense", "小聲一點。教官叫我們在這裡等。"],
		["stu_a", "tense", "外面到底在跑什麼？"],
	],
	# --- the second day and after ---
	"zhe_first": [
		["voice", "tense", "誰？…講話。會講話我才回。"],
		["player", "calm", "我是校慶推音箱的那個。你一個人？"],
		["zhe", "calm", "剩我一個。叫我阿哲。發電機還撐得住，燈跟儀器都還亮著。"],
		["zhe", "tense", "晚上樓下都是聲音。燈開著，我比較不怕。"],
	],
	"zhe_ask": [
		["zhe", "calm", "又是你。…我晚上到底要不要開燈？"],
	],
	"zhe_dark": [
		["zhe", "tense", "……關掉。好。那我就摸黑坐著聽。"],
		["zhe", "calm", "這顆電池我用不到了，從門縫塞給你。"],
	],
	"zhe_light": [
		["zhe", "tense", "所以我是燈塔就對了。"],
		["player", "tense", "……"],
		["zhe", "calm", "好啦。反正我也怕黑。"],
	],
	"zhe_again": [
		["zhe", "calm", "還在。你們那邊幾個人？"],
		["player", "calm", "每天早上點一次，才知道。"],
	],
	"zhe_safe": [
		["zhe", "tense", "那天晚上他們就站在這扇門外面。我連呼吸都用數的。"],
		["zhe", "glad", "還好燈是關的。…謝謝。"],
	],
	"stu_found": [
		["voice", "tense", "不要拉簾子！…你會講話？"],
		["player", "calm", "會。外面現在沒有東西。"],
		["stu_a", "tense", "我們班阿凱去開的門。門一開，我就跑了。我沒有回頭。"],
		["stu_a", "calm", "我叫阿妤。我還不敢出去。你有吃的嗎？"],
	],
	"stu_back": [
		["stu_a", "calm", "你回來了。…有找到吃的嗎？"],
	],
	"stu_bread": [
		["stu_a", "glad", "壓扁的也好吃。"],
		["stu_a", "calm", "最裡面那個置物櫃是我們社的，鑰匙給你。護膝、護肘都在裡面。"],
	],
	"stu_plate": [
		["stu_a", "glad", "壓扁的也好吃。"],
		["stu_a", "calm", "這是我打球的護膝，硬的那一片給你。你比較需要。"],
	],
	"stu_none": [
		["player", "calm", "…背包裡沒有了。"],
		["stu_a", "calm", "沒關係。你有回來就好。"],
	],
	"can_found": [
		["stu_c", "tense", "站住。我手上有鍋子。"],
		["player", "calm", "我手上只有點名簿。"],
		["stu_c", "tense", "…你是校慶那天推音箱的。門關上，快點。"],
		["stu_c", "calm", "我是小昀。102 的門不是我開的。我說了不要開。"],
	],
	"can_back": [
		["stu_c", "calm", "是你喔。外面還有幾個？"],
	],
	"can_bus": [
		["stu_c", "tense", "有個穿黃外套的女生，從公車上下來，手上都是血。車停在路口，門一直開著，沒有別人下來。"],
		["player", "tense", "廣播叫大家往公車站走。"],
		["stu_c", "tense", "……嗯。"],
		["stu_c", "calm", "這兩個麵包你拿去，鍋蓋也拿去，綁在身上擋得住牙齒。"],
	],
	"can_again": [
		["stu_c", "calm", "水龍頭會滴，我都用鍋子接。你們缺水再來拿。"],
	],
	"stu_again": [
		["stu_a", "calm", "簾子幫我拉好。明天你還會來嗎？"],
	],
	"suit_door": [
		["suit", "tense", "有人嗎？我看到燈了。拜託，外面只有我一個。"],
		["suit", "calm", "我姓許。校慶那天來看表演的。我不會吵，我坐角落就好。"],
	],
	"suit_known": [
		["suit", "tense", "有人嗎？拜託開門，外面只有我一個。"],
		["player", "tense", "嬰兒車是你推出去的。"],
		["suit", "tense", "……那不是我的小孩。他媽媽已經……我抱不動，我也跑不快。"],
		["suit", "tense", "你如果是我，你會怎麼做？"],
	],
}
const ASK := {
	"fair_jiahao": [["其實……那不是在稱讚你。", "jiahao:tell"], ["對，超嘉豪的。", "jiahao:keep"]],
	"jiahao_ask": [["其實……那不是在稱讚你。", "jiahao:tell"], ["對，超嘉豪的。", "jiahao:keep"]],
	"day_cen": [["我來繞一次。", "day:cen_a"], ["你繞，我看。", "day:cen_b"]],
	"day_you": [["這隻給我。", "day:you_a"], ["教我摺。", "day:you_b"]],
	"day_man": [["好吃。", "day:man_a"], ["有一點點鹹。", "day:man_b"]],
	"day_yang": [["（照著比一次。）", "day:yang_a"], ["（記在點名簿上。）", "day:yang_b"]],
	"found_huang": [["跟我回教室，門給你頂。", "pal:huang"], ["你先躲好，我再來接你。", "pal:later"]],
	"again_huang": [["走吧，跟我回教室。", "pal:huang"], ["再等我一下。", "pal:later"]],
	"found_qian": [["跟我回教室。", "pal:qian"], ["你先待在這裡。", "pal:later"]],
	"again_qian": [["走，跟我回教室。", "pal:qian"], ["再等我一下。", "pal:later"]],
	"found_jiahao": [["跟我回教室。", "pal:jiahao"], ["你先待著。", "pal:later"]],
	"found_jiahao_t": [["跟我回教室。", "pal:jiahao"], ["你先待著。", "pal:later"]],
	"again_jiahao": [["有。所以跟我走。", "pal:jiahao"], ["有。你先待著。", "pal:later"]],
	"race_ask": [["好，我跑一棒。", "sport:yes"], ["我還要推音箱。", "sport:no"]],
	"club_chess": [["我幫你跟他說。", "chess:tell"], ["你自己去說。", "chess:no"]],
	"club_magic": [["左邊那疊牌下面。", "club:card"], ["在你袖子裡。", "club:sleeve"]],
	"club_magic0": [["左邊那疊牌下面。", "club:card"], ["在你袖子裡。", "club:sleeve"]],
	"club_dance": [["好，跳一段。", "club:dance"], ["我在旁邊看就好。", "club:watch"]],
	"club_cheer": [["黃隊加油——！", "club:yell"], ["我今天喉嚨痛。", "club:quiet"]],
	"club_go": [["來一盤吧。", "club:go"], ["下次。", "club:nogo"]],
	"club_net": [["我們去旁邊講。", "club:aside"], ["還有薯條嗎？", "club:fries"]],
	"net_ask": [["門關好了，接上電池。", "net:power"], ["等一下，我先準備。", "net:later"]],
	"net_crowd": [["門關好了，接上電池。", "net:power"], ["我先叫他們出去等。", "net:later"]],
	"net_again": [["再接一次。", "net:power"], ["等一下。", "net:later"]],
	"race_again": [["再跑一次。", "sport:yes"], ["先讓我活著。", "sport:no"]],
	"suit_door": [["開門讓他進來。", "suit:open"], ["不開。", "suit:no"]],
	"suit_known": [["開門讓他進來。", "suit:open"], ["不開。", "suit:no"]],
	"zhe_first": [["把燈關掉。他們會跟著光走。", "zhe:dark"], ["燈開著吧。有光，他們就不會只往教室來。", "zhe:light"], ["我晚點再回來。", "zhe:later"]],
	"zhe_ask": [["把燈關掉。他們會跟著光走。", "zhe:dark"], ["燈開著吧。有光，他們就不會只往教室來。", "zhe:light"], ["我再想一下。", "zhe:later"]],
	"stu_found": [["這個麵包給妳。", "stu:bread"], ["我先去找吃的。", "stu:later"]],
	"can_found": [["校慶那天下午，妳有看到什麼嗎？", "can:bus"], ["妳先躲好，我會再來。", "can:later"]],
	"can_back": [["校慶那天下午，妳有看到什麼嗎？", "can:bus"], ["不多。妳先別出來。", "can:later"]],
	"stu_back": [["這個麵包給妳。", "stu:bread"], ["還沒有。", "stu:later"]],
}


static func lines(id: String) -> Array:
	## Small talk has only one line; it lives with the other lines in Lines.SAY.
	if EveLines.TALK.has(id):
		return EveLines.TALK[id]
	if T.has(id):
		return T[id]
	return [[id.get_slice("_", 0), "calm", Lines.say(id)]] if Lines.SAY.has(id) else []


static func choices(id: String) -> Array:
	return ASK.get(id, [])
