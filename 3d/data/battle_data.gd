# バトルサンプルのデータ（仲間・術技・ブースト攻撃・連携フィニッシュ・敵・掛け合い）
# 距離はメートル、時間は秒。power は攻撃力に掛ける倍率。
extends RefCounted

const PARTY := ["ren", "angie", "sona", "john"]

const CHARS := {
	"ren": {"name": "レン", "color": Color(0.95, 0.3, 0.3), "role": "melee", "hp": 1200, "atk": 62, "speed": 6.4,
		"combo": [
			{"anim": "atk1", "len": 0.34, "hit": [0.1], "reach": 2.3, "arc": 120, "power": 1.0, "knock": 1.2, "class": "light", "fx": "slash", "roll": -0.5},
			{"anim": "atk2", "len": 0.34, "hit": [0.1], "reach": 2.3, "arc": 120, "power": 1.0, "knock": 1.2, "class": "light", "fx": "slash", "roll": 2.6},
			{"anim": "atk3", "len": 0.52, "hit": [0.16], "reach": 2.8, "arc": 90, "power": 1.5, "knock": 4.0, "class": "heavy", "fx": "slash"},
		],
		"artes": [
			{"id": "majinken", "name": "魔神剣", "anim": "wave", "swings": ["atk4"], "len": 0.55, "hit": [0.16], "ag": 1, "power": 1.4,
				"proj": {"speed": 16.0, "life": 0.9, "radius": 0.9, "shape": "wave", "pierce": true}, "color": Color(1.0, 0.8, 0.45), "class": "heavy"},
			{"id": "kogahazan", "name": "虎牙破斬", "anim": "rise", "swings": ["atk1", "atk3"], "len": 0.7, "hit": [0.12, 0.38], "ag": 1, "power": 1.2,
				"reach": 2.6, "arc": 120, "knock": 0.5, "launch": 7.0, "color": Color(1.0, 0.55, 0.3), "class": "heavy", "fx": "rise"},
			{"id": "akisasame", "name": "秋沙雨", "anim": "multi", "swings": ["atk1", "atk2", "atk1", "atk2", "atk1", "atk2", "atk3"], "len": 0.95, "hit": [0.1, 0.2, 0.3, 0.4, 0.5, 0.6, 0.75], "ag": 2, "power": 0.55,
				"reach": 2.8, "arc": 70, "knock": 0.3, "lunge": 4.0, "color": Color(1.0, 0.9, 0.6), "class": "light", "fx": "slash", "finish_class": "heavy"},
		],
		"boost": {"name": "蒼破刃", "desc": "突進を止める", "counter": "charger", "color": Color(0.5, 0.8, 1.0)},
	},
	"angie": {"name": "アンジー", "color": Color(0.85, 0.45, 1.0), "role": "caster", "hp": 820, "atk": 70, "speed": 5.8,
		"combo": [
			{"anim": "atk1", "len": 0.4, "hit": [0.14], "reach": 2.0, "arc": 110, "power": 0.8, "knock": 1.0, "class": "light", "fx": "slash", "roll": 0.3},
			{"anim": "atk2", "len": 0.45, "hit": [0.14], "reach": 2.0, "arc": 110, "power": 0.9, "knock": 2.5, "class": "light", "fx": "slash", "roll": 2.8},
		],
		"artes": [
			{"id": "fireball", "name": "ファイアボール", "anim": "release", "len": 0.5, "cast": 0.45, "hit": [0.05, 0.15, 0.25], "ag": 1, "power": 0.9,
				"proj": {"speed": 15.0, "life": 1.6, "radius": 0.5, "shape": "fire", "homing": 6.0}, "color": Color(1.0, 0.5, 0.2), "class": "light"},
			{"id": "icicle", "name": "アイシクルレイン", "anim": "release", "len": 0.6, "cast": 0.9, "hit": [0.1, 0.3, 0.5], "ag": 2, "power": 1.3,
				"at_target": {"radius": 2.6, "shape": "ice"}, "color": Color(0.6, 0.9, 1.0), "class": "heavy"},
			{"id": "lightning", "name": "ライトニング", "anim": "release", "len": 0.5, "cast": 0.6, "hit": [0.15], "ag": 1, "power": 1.9,
				"at_target": {"radius": 1.8, "shape": "bolt"}, "color": Color(1.0, 0.95, 0.4), "class": "heavy"},
		],
		"boost": {"name": "フレイムピラー", "desc": "敵の予備動作を止める", "counter": "windup", "color": Color(1.0, 0.45, 0.25)},
	},
	"sona": {"name": "ソナ", "color": Color(0.35, 0.85, 0.85), "role": "gunner", "hp": 950, "atk": 54, "speed": 6.2,
		"combo": [
			{"anim": "atk1", "len": 0.22, "hit": [0.06], "power": 0.55, "class": "light", "proj": {"speed": 34.0, "life": 0.6, "radius": 0.35, "shape": "bullet"}},
			{"anim": "atk2", "len": 0.22, "hit": [0.06], "power": 0.55, "class": "light", "proj": {"speed": 34.0, "life": 0.6, "radius": 0.35, "shape": "bullet", "left": true}},
			{"anim": "atk3", "len": 0.22, "hit": [0.06], "power": 0.55, "class": "light", "proj": {"speed": 34.0, "life": 0.6, "radius": 0.35, "shape": "bullet"}},
			{"anim": "atk4", "len": 0.36, "hit": [0.08], "power": 0.9, "class": "heavy", "proj": {"speed": 38.0, "life": 0.6, "radius": 0.45, "shape": "bullet", "left": true}},
		],
		"artes": [
			{"id": "rapid", "name": "ラピッドショット", "anim": "shoot", "len": 0.75, "hit": [0.05, 0.15, 0.25, 0.35, 0.45, 0.55], "ag": 1, "power": 0.45,
				"proj": {"speed": 36.0, "life": 0.7, "radius": 0.35, "shape": "bullet", "alt": true}, "color": Color(0.7, 1.0, 1.0), "class": "light"},
			{"id": "healbullet", "name": "ヒールバレット", "anim": "shoot", "len": 0.6, "hit": [0.2], "ag": 2, "heal": 0.28, "color": Color(0.5, 1.0, 0.6)},
			{"id": "grenade", "name": "グレネード", "anim": "release", "len": 0.6, "hit": [0.2], "ag": 2, "power": 1.6,
				"proj": {"speed": 12.0, "life": 1.2, "radius": 0.4, "shape": "grenade", "lob": true, "blast": 3.0}, "color": Color(1.0, 0.6, 0.3), "class": "heavy"},
		],
		"boost": {"name": "シュートダウン", "desc": "飛んでいる敵を撃ち落とす", "counter": "flier", "color": Color(0.4, 1.0, 0.9)},
	},
	"john": {"name": "ジョン", "color": Color(1.0, 0.7, 0.3), "role": "brawler", "hp": 1500, "atk": 58, "speed": 6.0,
		"combo": [
			{"anim": "atk1", "len": 0.24, "hit": [0.07], "reach": 1.8, "arc": 90, "power": 0.75, "knock": 0.8, "class": "light", "fx": "punch"},
			{"anim": "atk2", "len": 0.24, "hit": [0.07], "reach": 1.8, "arc": 90, "power": 0.75, "knock": 0.8, "class": "light", "fx": "punch"},
			{"anim": "atk3", "len": 0.26, "hit": [0.08], "reach": 1.8, "arc": 90, "power": 0.8, "knock": 0.8, "class": "light", "fx": "punch"},
			{"anim": "atk4", "len": 0.45, "hit": [0.14], "reach": 2.0, "arc": 90, "power": 1.4, "knock": 3.5, "class": "heavy", "fx": "punch_big"},
		],
		"artes": [
			{"id": "renga", "name": "連牙", "anim": "atk1", "len": 0.7, "hit": [0.08, 0.18, 0.28, 0.38, 0.5], "ag": 1, "power": 0.6,
				"reach": 1.9, "arc": 90, "knock": 0.4, "lunge": 2.5, "swings": ["atk1", "atk2", "atk1", "atk2", "atk4"], "color": Color(1.0, 0.8, 0.4), "class": "light", "fx": "punch", "finish_class": "heavy"},
			{"id": "shouhaken", "name": "昇覇拳", "anim": "upper", "len": 0.65, "hit": [0.15], "ag": 1, "power": 1.7,
				"reach": 2.0, "arc": 100, "knock": 0.5, "launch": 8.0, "color": Color(1.0, 0.6, 0.2), "class": "heavy", "fx": "rise"},
			{"id": "kuuhashou", "name": "空破衝", "anim": "burst", "swings": ["atk2", "atk4"], "len": 0.7, "hit": [0.12, 0.3], "ag": 2, "power": 1.2,
				"reach": 2.4, "arc": 90, "knock": 5.0, "dash": 12.0, "color": Color(1.0, 0.85, 0.5), "class": "heavy", "fx": "punch_big"},
		],
		"boost": {"name": "ブレイクナックル", "desc": "硬い装甲を砕く", "counter": "armor", "color": Color(1.0, 0.75, 0.3)},
	},
}

# 連携フィニッシュ（操作キャラ＋仲間ひとり）
const STRIKES := {
	"ren+angie": "紅蓮剣・業火",
	"ren+sona": "蒼刃・星弾",
	"ren+john": "双牙・崩山撃",
	"angie+sona": "マジカル・バレット",
	"angie+john": "灼熱拳舞",
	"sona+john": "ゼロ距離ブレイク",
}

const ENEMIES := {
	"wolf": {"name": "草原ウルフ", "model": "wolf", "hp": 2200, "atk": 60, "speed": 4.6, "radius": 0.7, "type": "charger",
		"attacks": [
			{"id": "bite", "name": "噛みつき", "range": 2.2, "windup": 0.55, "active": 0.15, "recovery": 0.6, "power": 1.0, "shape": "circle", "size": 1.6, "offset": 1.3, "cool": 1.8},
			{"id": "rush", "name": "牙突", "range": 9.0, "min": 3.5, "windup": 0.9, "active": 0.45, "recovery": 0.8, "power": 1.3, "shape": "line", "size": 1.4, "length": 9.0, "dash": 20.0, "cool": 4.5, "counterable": true, "call": "john"},
		]},
	"bat": {"name": "ダスクバット", "model": "bat", "hp": 1300, "atk": 52, "speed": 5.0, "radius": 0.6, "type": "flier", "fly": true,
		"attacks": [
			{"id": "dive", "name": "急降下", "range": 3.0, "windup": 0.7, "active": 0.2, "recovery": 0.9, "power": 1.0, "shape": "circle", "size": 2.0, "offset": 1.2, "cool": 2.2, "call": "sona"},
		]},
	# 第2層：人の想いが灯った光。ふわふわ漂い、光の矢を撃つ。打たれ弱い
	"wisp": {"name": "迷い灯ウィスプ", "model": "wisp", "hp": 1700, "atk": 50, "speed": 3.6, "radius": 0.5, "type": "flier", "fly": true,
		"attacks": [
			{"id": "ray", "name": "灯火の矢", "range": 9.0, "windup": 0.9, "active": 0.2, "recovery": 0.8, "power": 1.0, "shape": "line", "size": 1.2, "length": 9.0, "cool": 2.6},
			{"id": "flare", "name": "明滅", "range": 2.6, "windup": 0.7, "active": 0.2, "recovery": 0.9, "power": 0.9, "shape": "circle", "size": 3.2, "offset": 0.0, "cool": 3.0},
		]},
	"golem": {"name": "苔むしたゴーレム", "model": "golem", "hp": 5200, "atk": 80, "speed": 2.2, "radius": 1.5, "type": "armor", "armor": 100.0,
		"attacks": [
			{"id": "slam", "name": "岩拳", "range": 3.2, "windup": 1.1, "active": 0.2, "recovery": 1.2, "power": 1.6, "shape": "circle", "size": 3.6, "offset": 1.8, "cool": 2.4, "call": "john"},
		]},
	"beast": {"name": "巨獣グランバウロス", "model": "beast", "hp": 40000, "atk": 95, "speed": 3.4, "radius": 2.6, "type": "boss", "armor": 160.0, "boss": true,
		"attacks": [
			# 爪撃→(怒り後は必ず)返し爪の2段。1段目を避けても2段目が来る
			{"id": "swipe", "name": "爪撃", "range": 5.5, "windup": 0.85, "active": 0.2, "recovery": 0.5, "power": 1.3, "shape": "line", "size": 6.0, "length": 5.5, "cool": 1.6, "anim": "swipe", "next": "swipe2", "next_chance": 0.45, "next_chance_rage": 1.0},
			{"id": "swipe2", "name": "返し爪", "range": 7.0, "windup": 0.5, "active": 0.2, "recovery": 1.0, "power": 1.1, "shape": "line", "size": 5.0, "length": 6.5, "cool": 0.0, "anim": "swipe", "chain_only": true},
			# 突進は通常1回、怒り後は3連続（毎回狙い直す）。突進中はカウンターのチャンス
			{"id": "charge", "name": "連続突進", "range": 22.0, "min": 6.0, "windup": 1.2, "active": 0.8, "recovery": 0.6, "power": 1.5, "shape": "line", "size": 4.0, "length": 18.0, "dash": 22.0, "cool": 6.0, "counterable": true, "repeat": [1, 3], "call": "john"},
			{"id": "stomp", "name": "地鳴らし", "range": 6.0, "windup": 1.3, "active": 0.2, "recovery": 1.2, "power": 1.4, "shape": "circle", "size": 9.0, "offset": 0.0, "cool": 5.0, "phase": 0, "call": "angie"},
			# 跳躍圧殺：遠くの仲間（後衛）を狙って飛び込む。着地点の赤丸から逃げる
			{"id": "leap", "name": "跳躍圧殺", "range": 26.0, "min": 7.0, "windup": 1.6, "active": 0.2, "recovery": 1.3, "power": 1.6, "shape": "circle", "size": 7.0, "offset": 0.0, "cool": 9.0, "leap": true, "warn": "跳んでくるぞ！", "far_target": true, "call": "sona"},
			{"id": "roar", "name": "大咆哮", "range": 30.0, "windup": 1.8, "active": 0.25, "recovery": 1.5, "power": 1.2, "shape": "circle", "size": 26.0, "offset": 0.0, "cool": 12.0, "phase": 1, "anim": "roar", "warn": "回避で避けろ！", "call": "angie"},
		]},
}

const WAVES := [
	{"label": "WAVE 1", "enemies": ["wolf", "wolf", "bat", "bat"]},
	{"label": "WAVE 2", "enemies": ["golem", "wolf", "bat"]},
	{"label": "BOSS", "enemies": ["beast"]},
]

# ショートチャット（戦闘中の掛け合い）。[話者, セリフ] の列
const CHATS := {
	"start": [
		[["ren", "来るぞ。陣形を崩すな"], ["angie", "任せて！ 今日の魔術は一味違うんだから"]],
		[["john", "よし、前は俺が受け持つ"], ["sona", "はいはい。撃ち漏らしは拾ってあげる"]],
	],
	"wave2": [[["sona", "硬いのが来たわね。ジョン、出番よ"], ["john", "おう、殻ごと割ってやる！"]]],
	"boss": [[["angie", "で、でっかい……！"], ["ren", "正面に立つな。突進は俺が止める"]]],
	"boss_call": [[["angie", "で、でっかい……！"], ["john", "突進は俺が受け止める。遠慮なく呼べ！"]]],
	"call": {
		"john": [["john", "受け止める！"]],
		"angie": [["angie", "させないわよ！"]],
		"sona": [["sona", "撃ち抜くよ"]],
	},
	# 仲間がそろうまでの掛け合い（レンとポッツ）
	"start_few": [
		[["pots", "敵影を確認。数は多くありません"], ["ren", "すぐ終わらせる"]],
		[["ren", "ナイン、下がってろ"], ["pots", "ナインの護衛は当機にお任せを"]],
	],
	"boss_few": [[["pots", "警告。体高、計測の上限を超えました"], ["ren", "……見れば分かる"]]],
	"counter_few": [["pots", "体勢の崩れを確認。好機です"], ["pots", "お見事。追撃を推奨します"]],
	"victory_few": [
		[["pots", "全個体の沈黙を確認。お見事です"], ["ren", "……先を急ぐぞ"]],
		[["pots", "損傷は軽微。良い戦いでした"], ["ren", "ナインは無事か"], ["pots", "はい。手を振っています"]],
	],
	"switch": {
		"ren": [["ren", "代わる。下がってろ"]],
		"angie": [["angie", "アンジーさんの出番ね！"]],
		"sona": [["sona", "援護は任せて"]],
		"john": [["john", "交代だ、いくぞ！"]],
	},
	"boost": {
		"ren": [["ren", "させるか！"]],
		"angie": [["angie", "燃えちゃえ！"]],
		"sona": [["sona", "落ちなさい"]],
		"john": [["john", "砕けろォ！"]],
	},
	"counter": [["sona", "ナイスタイミング！"], ["john", "いい連携だ！"], ["angie", "今の、息ぴったりじゃない？"], ["ren", "……助かった"]],
	"low": {
		"ren": [["ren", "くっ……まだだ"]],
		"angie": [["angie", "ちょっ、痛いってば！"]],
		"sona": [["sona", "……しくじったわね"]],
		"john": [["john", "なんの、これしき！"]],
	},
	"heal": [["sona", "じっとして。撃つわよ……回復弾だけど"]],
	"strike": [["angie", "決まったーっ！"], ["john", "最高の一撃だったな"], ["sona", "悪くないわね"]],
	"victory": [
		[["angie", "ふふん、魔術の勝利ね！"], ["sona", "半分以上は私の弾だけど？"], ["john", "まあまあ。全員の勝ちだ"], ["ren", "……ああ。よくやった"]],
	],
}

# キャラごとのAIの癖
const AI := {
	"ren": {"keep": 1.6, "arte_rate": 0.35},
	"angie": {"keep": 8.0, "arte_rate": 0.8},
	"sona": {"keep": 7.0, "arte_rate": 0.45},
	"john": {"keep": 1.3, "arte_rate": 0.4},
}
