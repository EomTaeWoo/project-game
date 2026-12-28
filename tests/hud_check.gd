extends RefCounted
## HUD가 그린 값(shown)과 실제 플레이어 값이 다르면 무엇이 다른지 돌려준다.
static func diff(main) -> String:
	var s: Dictionary = main.get_node("HUD/Status").shown
	var p = main.player
	if s.is_empty(): return ""     # 아직 한 번도 안 그림
	if s.hp_text != "%d / %d" % [p.hp, p.Combat.PLAYER_HP] or s.hp != p.hp: return "HP %s != %d" % [s.hp_text, p.hp]
	if int(s.mp_text.split(" ")[0]) != floori(p.skills.mp) or s.mp != p.skills.mp: return "MP %s != %f" % [s.mp_text, p.skills.mp]
	if int(s.gauge_text) != floori(p.skills.gauge): return "GAUGE %s != %f" % [s.gauge_text, p.skills.gauge]
	for i in 5:
		var cd: float = p.skills.cooldowns[i]
		var t: String = s.cooldown_texts[i]
		if s.cooldowns[i] != cd or (t == "") != (cd <= 0.0): return "CD%d %s != %f" % [i, t, cd]
		if t != "" and (float(t) < cd - 0.0001 or float(t) - cd > (0.1001 if "." in t else 1.0)): return "CD%d %s != %f" % [i, t, cd]
	return ""
