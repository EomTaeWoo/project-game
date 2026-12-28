extends Node
## 단계 3(이슈 #7) 방 진행 확인: 실제 입력만으로 조작하는 봇이 방 3개를 차례로 클리어한다.
## 몬스터 체력·플레이어 체력은 게임 값 그대로 쓴다. 실패가 있으면 종료 코드 1.
const RData := preload("res://data/room_data.gd")
const Combat := preload("res://data/combat_data.gd")
const Room := preload("res://scripts/room_config.gd")
const MOVES := ["move_left", "move_right", "move_up", "move_down"]

var main; var p; var rooms
var fails := 0


func check(name: String, ok: bool, detail := "") -> void:
	if not ok:
		fails += 1
	print("PASS " if ok else "FAIL ", name, "  ", detail)


func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func release() -> void:
	for a in MOVES + ["attack", "skill_1", "skill_2", "skill_3", "skill_4", "awakening"]: Input.action_release(a)


func walk_to(goal: Vector2) -> void:
	var to: Vector2 = goal - p.position
	if absf(to.x) > 12.0: Input.action_press("move_right" if to.x > 0.0 else "move_left")
	if absf(to.y) > 12.0: Input.action_press("move_down" if to.y > 0.0 else "move_up")


## 장판이 보이면 비키고, 아니면 가장 가까운 적과 라인을 맞춰 때린다.
func bot(f: int) -> void:
	release()
	for zone in main.get_node("Hazards").get_children():
		if absf(p.position.y - zone.position.y) < 100.0 and absf(p.position.x - zone.position.x) < 260.0:
			walk_to(Vector2(p.position.x, zone.position.y + (130.0 if zone.position.y < 800.0 else -130.0)))
			return
	var best = null
	for m in get_tree().get_nodes_in_group("monsters"):
		if m.can_be_hit() and (best == null or m.position.distance_to(p.position) < best.position.distance_to(p.position)):
			best = m
	if best == null: return
	var dx: float = best.position.x - p.position.x
	walk_to(Vector2(best.position.x - signf(dx) * 110.0, best.position.y))
	if absf(dx) < 150.0 and absf(best.position.y - p.position.y) < 30.0:
		release()
		if signf(dx) != p.facing: Input.action_press("move_right" if dx > 0.0 else "move_left")
		if f % 60 == 0: Input.action_press("skill_%d" % (1 + (f / 60) % 4))
		if f % 90 == 45: Input.action_press("awakening")
		Input.action_press("attack")


func _ready() -> void:
	seed(7)
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await frames(2)
	p = main.get_node("World/Player"); rooms = main.get_node("Rooms")
	var go = main.get_node("HUD/GoSign"); var cam = main.get_node("Camera2D")
	for i in RData.ROOMS.size():
		var width: float = RData.ROOMS[i].width
		check("방 %d 시작: 폭·카메라 경계 재설정" % (i + 1), rooms.index == i and Room.width == width
			and cam.limit_right == int(width) and p.position.x < 400.0, "폭 %d" % width)
		check("방 %d 시작: 이전 방 몬스터·이펙트 없음, GO 숨김" % (i + 1), get_tree().get_nodes_in_group("monsters").is_empty()
			and main.get_node("Effects").get_child_count() == 0 and not go.visible)
		if i == 0:     # 전멸 전에는 오른쪽 끝에 가도 넘어가지 않는다
			p.position.x = width
			await frames(60)
			check("클리어 전에는 다음 방으로 못 감", rooms.index == 0 and rooms.phase == "fight")
			p.position.x = RData.ENTRY_X
		var f := 0
		var hurt := 0
		var revived := 0
		var last_hp: int = p.hp
		var kinds := {}
		while rooms.phase == "fight" and f < 60 * 180:
			f += 1
			bot(f)
			await frames(1)
			for m in get_tree().get_nodes_in_group("monsters"): kinds[m.kind] = true
			if p.hp < last_hp: hurt += last_hp - p.hp
			if p.hp > last_hp: revived += 1
			last_hp = p.hp
		release()
		check("방 %d 클리어" % (i + 1), rooms.phase == "cleared", "%.0fs, 받은 피해 %d, 부활 %d, 종류 %s" % [f / 60.0, hurt, revived, kinds.keys()])
		check("방 %d 안내 표시" % (i + 1), go.visible and go.mode == ("end" if i == 2 else "go"), go.mode)
		while p.state != "free": await frames(1)
		Input.action_press("move_right")
		var n := 0
		while n < 60 * 12 and (rooms.phase != "fight" if i < 2 else p.position.x < Room.width - Room.EDGE_MARGIN):
			n += 1
			await frames(1)
		Input.action_release("move_right")
	check("마지막 방 오른쪽 끝(보스방 입구) 도달", rooms.index == 2 and p.position.x == Room.width - Room.EDGE_MARGIN)
	await frames(30)
	check("마지막 방에서는 더 넘어가지 않음", rooms.index == 2 and rooms.phase == "cleared")
	print("RESULT ", "ALL PASS" if fails == 0 else "%d FAILED" % fails)
	get_tree().quit(1 if fails else 0)
