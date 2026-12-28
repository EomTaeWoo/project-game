extends Label
## 마나·각성 게이지·쿨타임 임시 글자 표시. 정식 HUD(단계 5)가 나오면 바꾼다.

const Data := preload("res://data/skill_data.gd")


func _process(_delta: float) -> void:
	var player := get_tree().get_first_node_in_group("player")
	if player == null:
		return
	var parts: Array[String] = []
	for i in Data.SKILLS.size():
		var cd: float = player.skills.cooldowns[i]
		parts.append("[%s] %s" % [Data.SKILLS[i].key, "%.1f" % cd if cd > 0.0 else Data.SKILLS[i].name])
	text = "MP %d/%d    GAUGE %d%%\n%s" % [player.skills.mp, Data.MP_MAX,
		player.skills.gauge / Data.GAUGE_MAX * 100.0, "    ".join(parts)]
