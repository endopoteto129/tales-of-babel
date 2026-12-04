# お金の釣り合いの確認： -- --econ（層ごとの、敵と宝箱から入るガルドと、装備の値段）
extends Node


func _ready() -> void:
	var carry := 0
	for fl in range(1, 8):
		var fm: Dictionary = DB.FieldMaps.MAPS[fl]
		var sc: float = DB.floor_data(fl)["scale"]
		var eg := 0
		var cg := 0
		var groups := 0
		var all_objs: Array = [fm["objects"]]
		for rid in fm.get("rooms", {}):
			all_objs.append(fm["rooms"][rid]["objects"])
		for objs in all_objs:
			for k in objs:
				var o: Dictionary = objs[k]
				if o.has("g"):
					groups += 1
					for e in o["g"]:
						eg += int(DB.Enemies.DATA[e].get("gald", 10) * sc)
				if o.has("gald"):
					cg += int(o["gald"])
		for e in DB.floor_data(fl)["boss"]:
			eg += int(DB.Enemies.DATA[e].get("gald", 10) * sc)
		var quiz := 300 if DB.Towns.QUIZ.has(fl) else 0
		var stock: Array = DB.Equipment.stock_for(fl)
		var newest := 0
		var t: int = clampi(fl - 1, 0, 5)
		for eid in stock:
			if eid.ends_with("_%d" % t):
				newest += int(DB.Equipment.get_item(eid)["price"])
		var inc := eg + cg + quiz
		carry += inc
		print("[econ] F%d groups=%d enemy=%d chest=%d quiz=%d floor_total=%d cumulative=%d newest_tier_all=%d" % [fl, groups, eg, cg, quiz, inc, carry, newest])
	get_tree().quit()
