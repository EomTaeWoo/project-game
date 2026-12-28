extends RefCounted
## 테스트용 봇: 실제 입력(Input 액션)만으로 조작한다. 장판이 보이면 비키고, 아니면 가까운 적을 때린다.
const Combat := preload("res://data/combat_data.gd")
const MOVES := ["move_left", "move_right", "move_up", "move_down"]
const ACTIONS := ["attack", "skill_1", "skill_2", "skill_3", "skill_4", "awakening"]

var main; var p


func _init(main_node: Node) -> void:
	main = main_node
	p = main.get_node("World/Player")


func press(action: String) -> void:
	Input.action_press(action)


## 체력이 다하면 게임오버로 판이 끝나므로, 진행만 보는 테스트에서는 위험해지면 채워 준다(가장 센 공격이 180). 채웠으면 true.
func top_up() -> bool:
	if p.hp > 180 or p.hp <= 0: return false
	p.hp = Combat.PLAYER_HP
	return true


func release() -> void:
	for a in MOVES + ACTIONS: Input.action_release(a)


func walk_to(goal: Vector2) -> void:
	var to: Vector2 = goal - p.position
	if absf(to.x) > 12.0: press("move_right" if to.x > 0.0 else "move_left")
	if absf(to.y) > 12.0: press("move_down" if to.y > 0.0 else "move_up")


## 이 장판을 보고 피할 것인가. 사람을 흉내 내는 봇(human_bot.gd)이 바꾼다.
func sees(_zone) -> bool:
	return true


func dodge() -> bool:
	for zone in main.get_node("Hazards").get_children():
		if zone.is_queued_for_deletion() or not sees(zone): continue
		if zone.shape == "flood":
			walk_to(zone.position)
			return true
		var half: float = zone.depth if zone.shape == "rect" else zone.radius.y
		var near := false      # 조금 여유를 두고 본다
		for off in [Vector2.ZERO, Vector2(30, 0), Vector2(-30, 0), Vector2(0, 16), Vector2(0, -16)]:
			near = near or zone.contains(p.position + off)
		if near:
			var side := 1.0 if p.position.y >= zone.position.y else -1.0
			if zone.position.y + side * (half + 30.0) > 972.0 or zone.position.y + side * (half + 30.0) < 594.0: side = -side
			walk_to(Vector2(p.position.x, zone.position.y + side * (half + 45.0)))
			return true
	return false


func play(f: int) -> void:
	release()
	if dodge(): return
	var best = null
	for m in main.get_tree().get_nodes_in_group("monsters"):
		if m.can_be_hit() and (best == null or m.position.distance_to(p.position) < best.position.distance_to(p.position)):
			best = m
	if best == null: return
	var dx: float = best.position.x - p.position.x
	walk_to(Vector2(best.position.x - signf(dx) * 110.0, best.position.y))
	if absf(dx) < 150.0 and absf(best.position.y - p.position.y) < 30.0:
		release()
		if signf(dx) != p.facing: press("move_right" if dx > 0.0 else "move_left")
		if f % 60 == 0: press("skill_%d" % (1 + (f / 60) % 4))
		if f % 90 == 45: press("awakening")
		press("attack")
