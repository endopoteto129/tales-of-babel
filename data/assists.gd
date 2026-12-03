# 援護：仲間がレン（操作キャラ）を助けに割り込む技。
# きっかけは「ジャストガード／ジャスト回避」「ピンチでかばう」「奇襲」。
# ranged: その場から撃つ（アンジー・ソナ）。false: 敵のそばへ飛び込む。
extends RefCounted

const DATA := {
	"ren": {"name": "割り込み斬り", "power": 2.2, "knock": 160.0, "launch": 0.0, "ranged": false, "color": Color(1.0, 0.85, 0.6)},
	"angie": {"name": "雷撃", "power": 2.0, "knock": 60.0, "launch": 0.0, "ranged": true, "magic": true, "element": "thunder", "color": Color(1.0, 0.95, 0.45)},
	"sona": {"name": "狙撃", "power": 1.9, "knock": 120.0, "launch": 0.0, "ranged": true, "color": Color(0.7, 0.95, 1.0)},
	"jin": {"name": "居合・燕返し", "power": 2.6, "knock": 80.0, "launch": 380.0, "ranged": false, "color": Color(0.85, 0.8, 1.0)},
	"john": {"name": "盾撃", "power": 2.1, "knock": 320.0, "launch": 0.0, "ranged": false, "color": Color(1.0, 0.7, 0.4)},
}

# 援護のときの一言（短く。戦闘を止めない）
const LINES := {
	"assist": {
		"ren": ["下がってろ！", "そこだ！"],
		"angie": ["任せなさい！", "痺れなさい！", "隙だらけよ！"],
		"sona": ["援護する！", "そこ！", "今のうちに！"],
		"jin": ["隙ありや！", "ほな、いくで！"],
		"john": ["任せろ！", "おらぁっ！"],
	},
	"cover": {
		"ren": ["……下がれ！"],
		"angie": ["させないわよ！", "障壁、間に合った！"],
		"sona": ["撃ち落とす！", "危ない！"],
		"jin": ["おっと、そうはさせへん！"],
		"john": ["俺の後ろにいろ！", "効かねえな！"],
	},
	"ambush": {
		"angie": ["後ろ！"],
		"sona": ["後ろよ！"],
		"jin": ["後ろや！"],
		"john": ["後ろだ！"],
		"pots": ["後方に敵性反応！"],
	},
}
