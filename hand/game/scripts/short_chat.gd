# 戦闘中のショートチャット(お試し)。出来事ごとの候補から、いる仲間だけで話せるものを順に流す
class_name ShortChat
extends Node

# 出来事 -> 会話の候補。会話は [話す人, 台詞] の列
const TALKS := {
	"rage": [
		[["raiga", "まだ立つのかよ……！"], ["lilica", "さっきより速いわ。続けて来る！"], ["ren", "大丈夫。二人の手が、ここにある"]],
	],
	"start": [
		[["raiga", "数だけは多いな。レン、遅れんなよ！"], ["ren", "うん、頼りにしてる！"]],
		[["lilica", "魔導書、まだ白紙が多いんだけど……"], ["ren", "書いてあるページだけで十分だよ"]],
		[["bram", "こ、怖くないです。怖くないですとも"], ["sierra", "盾、逆さよ"]],
		[["sierra", "怪我人は出さないでね。私の仕事が増えるから"], ["raiga", "善処する"]],
		[["raiga", "うおお、燃えてきた！"], ["lilica", "暑苦しいから離れて"]],
	],
	"barrier": [
		[["raiga", "赤い壁か。俺の剣で叩き割れ！"]],
		[["raiga", "硬えのは任せろ。……たぶん折れねえ！"]],
	],
	"chant": [
		[["lilica", "長い詠唱ね。私の魔法で黙らせて！"]],
		[["lilica", "あれは避けられないわ。今すぐ止めるの！"]],
	],
	"curse": [
		[["bram", "魂を削られています！ 僕の盾で断ち切って！"]],
		[["sierra", "全員の顔色が悪いわ。ブラム、お願い"], ["bram", "は、はい！ 盾の出番ですね！"]],
	],
	"regen": [
		[["sierra", "治りが早すぎる。私の弾で止めなさい"]],
		[["sierra", "敵の治療は頼まれてないわ。撃って"]],
	],
	"stop_barrier": [
		[["raiga", "見たか、一撃だ！"], ["ren", "剣、大丈夫？"], ["raiga", "……ちょっと欠けた"]],
		[["raiga", "割れたぞ、たたみかけろ！"]],
	],
	"stop_chant": [
		[["lilica", "詠唱の早さなら……負けるけど、邪魔なら得意よ"]],
		[["lilica", "はい、そこまで。静かにしてなさい"]],
	],
	"stop_curse": [
		[["bram", "断ち切りました！ 皆さん、ご無事で！"], ["ren", "助かったよ、ブラム"]],
		[["raiga", "息が楽になったぜ"], ["bram", "お役に立てて、よかったです……！"]],
	],
	"stop_regen": [
		[["sierra", "これで傷はふさがらない。今よ"]],
		[["raiga", "医者が言うと怖えな"], ["sierra", "次はあなたを診ましょうか"]],
	],
	"just": [
		[["raiga", "いい避けだ！"]],
		[["lilica", "今の、ちょっと格好よかったかも"], ["ren", "え、何か言った？"], ["lilica", "言ってない！"]],
		[["sierra", "心臓に悪い避け方ね、レン君"]],
		[["bram", "お見事です！"]],
	],
	"low": [
		[["sierra", "レン君、下がって。銃なら撃つたびに治せるわ"]],
		[["bram", "僕が前に立ちます。盾を使ってください！"]],
		[["raiga", "おい、倒れたら承知しねえぞ！"], ["ren", "まだ……手は離さない！"]],
		[["lilica", "ちょっと、無茶しないでよ！"]],
	],
	"blast": [
		[["lilica", "だから止めてって言ったのに……！"], ["ren", "ごめん、次は止める！"]],
		[["raiga", "ぐっ……効いたぜ、今のは"]],
	],
	"ovl": [
		[["raiga", "全員でいくぞ！"], ["ren", "みんなの手、借りるよ！"]],
	],
	"clear": [
		[["raiga", "へっ、楽勝だな"], ["lilica", "膝、震えてるわよ"]],
		[["bram", "終わったら、温かいスープにしましょう"], ["ren", "賛成！"]],
		[["sierra", "はい、怪我した人は並んで"], ["raiga", "俺は平気だ"], ["sierra", "あなたが最初よ"]],
		[["lilica", "ふう。……手、もう離していいわよ"], ["ren", "あ、ごめん"]],
	],
	"idle": [
		[["raiga", "なあ、これ勝ったら肉な"], ["bram", "煮込みでよければ"]],
		[["lilica", "レンの手って、いつもあったかいわね"], ["ren", "そうかな？"]],
		[["bram", "前に出るのが、少しだけ怖くなくなりました"], ["ren", "一緒だからね"]],
		[["sierra", "ライガ君、包帯がほどけてる"], ["raiga", "後にしろ、後に！"]],
		[["raiga", "ひびくらい味だろ、味"], ["lilica", "折れてから言いなさいよ"]],
	],
}
const URGENT := ["rage", "barrier", "chant", "curse", "regen", "low", "blast"]

var battle: Node
var _lines: Array = []
var _t := 0.0          # いまの台詞の残り秒
var _quiet := 0.0      # 最後に誰かが話してからの秒
var _next := {}        # 出来事ごとの次の候補
var _low_said := false

func setup(b: Node) -> ShortChat:
	battle = b
	return self

func wave_start() -> void:
	_low_said = false
	_lines.clear(); _t = 0.0; _quiet = 0.0
	battle.hud.chat_hide()
	get_tree().create_timer(3.8, false).timeout.connect(say.bind("start"))

func say(ev: String) -> void:
	if battle.frozen: return
	var urgent := ev in URGENT
	if (_t > 0.0 or _lines.size() > 0) and not urgent: return
	if not urgent and ev not in ["clear", "ovl", "start"] and _quiet < 5.0: return
	var list: Array = TALKS[ev]
	var from: int = _next.get(ev, randi() % list.size())
	for k in list.size():
		var i := (from + k) % list.size()
		if list[i].all(func(l): return l[0] == "ren" or l[0] in battle.unlocked):
			_next[ev] = i + 1
			_lines = list[i].duplicate()
			_t = 0.0
			return

func tick(delta: float) -> void:
	if battle.frozen: return
	var r: Ren = battle.ren
	if r.hp < Ren.MAX_HP * 0.28 and r.state != "down" and not _low_said:
		_low_said = true
		say("low")
	if _t > 0.0:
		_t -= delta
		if _t <= 0.0 and _lines.is_empty(): battle.hud.chat_hide()
		return
	if _lines.is_empty():
		_quiet += delta
		if _quiet > 15.0 and not battle._wave_clear: say("idle")
		return
	var l: Array = _lines.pop_front()
	_t = 1.3 + 0.075 * String(l[1]).length()
	_quiet = 0.0
	battle.hud.chat_show(l[0], l[1])
