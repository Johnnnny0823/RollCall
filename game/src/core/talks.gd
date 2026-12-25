class_name Talks
extends RefCounted
## Conversations for the box with the portraits. One entry is a list of [who, mood, text]; mood is calm, tense or glad
## and picks the portrait. ASK holds what the player can answer at the end: [text, pick].

const T := {
	"start": [
		["cen", "glad", "你終於來了。舞台前和中庭都有插座，音箱推去哪裡你決定。"],
		["player", "calm", "這顆輪子還是歪的？"],
		["cen", "calm", "從大一歪到現在。推慢一點，它會往左跑。"],
	],
	"tell_zhe": [
		["zhe", "tense", "你是誰？…不要開門，在外面講就好。"],
		["player", "calm", "這棟樓只剩你一個人？"],
	],
}
const ASK := {
	"tell_zhe": [["晚上不要開燈，他們會跟著光走。", "zhe:dark"], ["我天黑前再來找你。", "zhe:later"]],
}


static func lines(id: String) -> Array:
	return T.get(id, [])


static func choices(id: String) -> Array:
	return ASK.get(id, [])
