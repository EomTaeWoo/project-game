extends Node
## 단계 3(이슈 #7) 몬스터·플레이어 피격 확인. 항목마다 PASS/FAIL, 실패가 있으면 종료 코드 1.
const MData := preload("res://data/monster_data.gd")
const Combat := preload("res://data/combat_data.gd")
const Room := preload("res://scripts/room_config.gd")

var main; var p; var rooms
var fails := 0


func check(name: String, ok: bool, detail := "") -> void:
	if not ok:
		fails += 1
	print("PASS " if ok else "FAIL ", name, "  ", detail)


func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func tap(action: String) -> void:
	Input.action_press(action)
	await frames(2)
	Input.action_release(action)


func monsters() -> Array:
	return get_tree().get_nodes_in_group("monsters")


## 방 진행은 끄고 몬스터를 직접 세운다. ready = true면 등장이 끝난 상태로 시작.
func put(kind: String, pos: Vector2, ready := true) -> Node2D:
	rooms._spawn(kind, "portal", Vector2.ZERO)
	var m = monsters().back()
	m.position = pos
	if ready:
		m._to_idle()
		m.cooldown = 0.0
		m.side = m._side_now()
	return m


func reset(pos := Vector2(1000, 780)) -> void:
	for m in monsters(): m.free()
	for g in ["effects", "hazards"]:
		for n in get_tree().get_first_node_in_group(g).get_children(): n.free()
	for i in 200:
		if p.state == "free": break
		await frames(1)
	p.hp = Combat.PLAYER_HP; p.invuln = 0.0; p.hitstop = 0.0
	p.skills.mp = 100.0; p.skills.cooldowns.fill(0.0); p.skills.gauge = 0.0
	p.position = pos; p._set_facing(1)
	await frames(2)


func _ready() -> void:
	seed(7)
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	p = main.get_node("World/Player"); rooms = main.get_node("Rooms")
	rooms.phase = "off"
	main.set_room_width(3840.0)
	await frames(2)
	await spawning()
	await melee()
	await ranged()
	await heavy()
	await hurt()
	await crowd()
	print("RESULT ", "ALL PASS" if fails == 0 else "%d FAILED" % fails)
	get_tree().quit(1 if fails else 0)


func spawning() -> void:
	await reset()
	var m = put("melee", Vector2(1200, 780), false)
	await tap("skill_3")
	await frames(15)
	check("등장 중 무적", m.hp == m.max_hp and m.state == "spawn")
	while m.state == "spawn": await frames(1)
	check("등장 직후 짧은 무적", not m.can_be_hit() and m.invuln > 0.3, "%.2fs" % m.invuln)
	await frames(26)
	check("무적이 끝나면 맞음", m.can_be_hit())
	await reset()
	rooms._spawn("melee", "right", Vector2(200, 780))
	m = monsters().back()
	var view_right: float = main.camera_target().x + 960.0
	check("화면 밖에서 등장", m.position.x - m.half_width > view_right)
	while m.state == "spawn": await frames(1)
	check("걸어 들어와 화면 안에서 시작", m.position.x < view_right - 100.0, "x=%.0f" % m.position.x)


func melee() -> void:
	await reset()
	var m = put("melee", Vector2(1600, 610))
	for i in 600:
		if m.state == "windup": break
		await frames(1)
	check("근접형: 깊이를 맞춘 뒤 공격", m.state == "windup" and absf(m.position.y - p.position.y) <= MData.ALIGN,
		"깊이 차 170 → %.0f" % absf(m.position.y - p.position.y))
	var x: float = p.position.x
	while p.hp == Combat.PLAYER_HP and m.state != "idle": await frames(1)
	check("근접형 타격: 체력 감소 + 경직", p.hp == Combat.PLAYER_HP - 40 and p.state == "hitstun")
	Input.action_press("move_right")
	await frames(10)
	Input.action_release("move_right")
	check("경직 중 이동 불가 + 넉백", p.state == "hitstun" and absf(p.position.x - (x - 50.0)) < 1.0, "%.0fpx" % (p.position.x - x))
	await reset()
	m = put("melee", Vector2(1110, 780))
	while m.state != "windup": await frames(1)
	p.position.y += 60.0
	await frames(50)
	check("깊이 60 어긋나면 안 맞음", p.hp == Combat.PLAYER_HP)
	await reset()
	m = put("melee", Vector2(1120, 780))
	while m.state != "windup": await frames(1)
	await tap("attack")
	await frames(8)
	check("근접형은 맞으면 경직(공격 취소)", m.state == "hitstun" and m.hp < m.max_hp)
	Input.action_press("attack")
	var downed := false
	for i in 900:   # 넘어지면 밀려났다가 다시 다가오므로 넉넉히
		if not is_instance_valid(m): break
		downed = downed or m.state == "down"
		await frames(1)
	Input.action_release("attack")
	check("근접형 다운 후 처치되면 사라짐", downed and monsters().is_empty())


func ranged() -> void:
	await reset(Vector2(1500, 780))
	var m = put("ranged", Vector2(1650, 640))
	m.cooldown = 99.0
	await frames(240)
	var d: float = absf(m.position.x - p.position.x)
	check("원거리형: 가까우면 물러나 거리 유지", d >= MData.KINDS.ranged.keep.x and d <= MData.KINDS.ranged.keep.y, "%.0fpx" % d)
	check("원거리형: 라인을 맞춤", absf(m.position.y - p.position.y) <= MData.ALIGN)
	m.cooldown = 0.0
	for i in 200:
		if p.hp < Combat.PLAYER_HP: break
		await frames(1)
	check("투사체 명중", p.hp == Combat.PLAYER_HP - 30 and p.state == "hitstun")
	await reset(Vector2(1500, 780))
	m = put("ranged", Vector2(2050, 780))
	while m.state != "strike": await frames(1)
	p.position.y += 60.0
	m.cooldown = 99.0
	await frames(100)
	check("투사체는 깊이가 어긋나면 지나감", p.hp == Combat.PLAYER_HP, "hp=%d" % p.hp)


func heavy() -> void:
	await reset()
	var m = put("heavy", Vector2(1160, 780))
	m.cooldown = 99.0
	m.data = m.data.duplicate()
	m.data.speed = Vector2.ZERO   # 스스로 걷는 것과 넉백을 구분하려고 걸음을 멈춰 둔다
	await frames(60)
	var x: float = m.position.x
	var bad := []
	for action in ["attack", "skill_1", "skill_3", "skill_4", "skill_2"]:
		p.skills.mp = 100.0
		var hp: int = m.hp
		m.hp = 340
		await tap(action)
		var flashed := false
		for i in 110:
			flashed = flashed or m.flash > 0.0
			if m.state != "idle" or m.height > 0.0 or m.hitstop > 0.0: bad.append(action)
			if p.state == "free" and m.hp < 340: break
			await frames(1)
		if not flashed or m.hp >= 340: bad.append(action + " 안 맞음")
	check("덩치형 슈퍼아머: 기본공격·스킬 4개에 경직·넉백·띄우기 없음, 플래시만", bad.is_empty() and m.position.x == x,
		"%s 이동 %.1fpx" % [bad, m.position.x - x])
	await reset()
	m = put("heavy", Vector2(1170, 780))
	while m.state != "windup": await frames(1)
	var hazards = main.get_node("Hazards")
	check("내려찍기 전 붉은 원형 장판", hazards.get_child_count() == 1 and hazards.z_index == -5
		and hazards.get_child(0).position == p.position)
	var t := 0
	m.hp = 340
	await tap("attack")     # 예고 중에 맞아도 끊기지 않는다
	t += 2
	while p.hp == Combat.PLAYER_HP and t < 200:
		t += 1
		await frames(1)
	check("장판이 뜬 뒤 0.8초 이상 지나 타격", t / 60.0 >= 0.8 and t < 200, "%.2fs" % (t / 60.0))
	check("내려찍기에 맞으면 다운", p.state == "knockdown" and p.hp == Combat.PLAYER_HP - 110, p.state)
	var seen := []
	while p.state != "free":
		if not seen.has(p.state): seen.append(p.state)
		await frames(1)
	check("다운 → 기상 → 조작 가능", seen == ["knockdown", "down", "getup"] and p.invuln > 0.5, "%s 기상 후 무적 %.2fs" % [seen, p.invuln])
	await frames(2)
	check("타격 뒤 장판이 사라짐", hazards.get_child_count() == 0)
	for dir in ["move_down", "move_up", "move_left"]:   # 0.3초 뒤에 반응해도 걸어서 피할 수 있다
		await reset()
		m = put("heavy", Vector2(1170, 780))
		while m.state != "windup": await frames(1)
		await frames(18)
		Input.action_press(dir)
		while m.state == "windup": await frames(1)
		Input.action_release(dir)
		await frames(5)
		check("0.3초 뒤 반응해도 회피 가능(%s)" % dir, p.hp == Combat.PLAYER_HP)
	await reset()
	m = put("heavy", Vector2(1170, 780))
	while m.state != "windup": await frames(1)
	await frames(20)
	p.skills.gauge = 100.0
	await tap("awakening")
	await frames(30)
	var progress: float = m._zone.progress
	await frames(10)
	check("각성기 컷신 중 내려찍기도 멈춤", m._zone.progress == progress and p.hp == Combat.PLAYER_HP)
	m.hp = 5
	while p.state != "free": await frames(1)
	await frames(2)
	check("예고 중 처치되면 장판도 사라짐", hazards.get_child_count() == 0 and p.hp == Combat.PLAYER_HP)


func hurt() -> void:
	await reset()
	for at in [Vector2(890, 780), Vector2(1110, 780), Vector2(1000, 760)]: put("melee", at)
	for at in [Vector2(1500, 780), Vector2(500, 780)]: put("ranged", at)
	var last_hp: int = p.hp
	var since := 999
	var shortest := 999
	var hits := 0
	for i in 900:
		since += 1
		if p.hp < last_hp:
			hits += 1
			shortest = mini(shortest, since)
			since = 0
		last_hp = p.hp
		await frames(1)
	check("5마리에게 둘러싸여도 0.8초 안에 다시 맞지 않음", hits >= 4 and shortest >= 47, "%d번 피격, 최소 간격 %.2fs" % [hits, shortest / 60.0])
	await reset()
	var atk: Dictionary = MData.KINDS.melee.attack
	await tap("skill_1")
	await frames(30)
	p.take_hit(-1, atk)
	check("맞으면 쓰던 스킬이 끊김", p.state == "hitstun" and p.skills.current == -1)
	check("무적 시간에는 다시 맞지 않음", not p.take_hit(-1, atk) and p.hp == Combat.PLAYER_HP - 40)
	await frames(70)
	p.hp = 10
	p.take_hit(1, atk)
	check("체력이 다하면 쓰러짐", p.hp == 0 and p.state == "knockdown")
	for i in 240: await frames(1)
	check("체력이 다하면 일어나지 않고 게임오버", p.hp == 0 and p.state == "dead" and rooms.phase == "gameover")
	rooms.phase = "off"; p.state = "free"; p.set_physics_process(true)   # 다음 확인을 위해 되살린다
	await reset(Vector2(60, 780))
	p.take_hit(-1, MData.KINDS.heavy.attack)
	await frames(30)
	check("넉백은 방 경계에서 멈춤", p.position.x == Room.EDGE_MARGIN)


## 가만히 있을 때와 돌아다닐 때, 벨트 끝에 붙었을 때 서로 겹쳐 서는지 본다.
func crowd() -> void:
	for spot in [Vector2(1500, 780), Vector2(1500, 594), Vector2(48, 972)]:
		for walk in [false, true]:
			await reset(spot)
			for i in 4: put("melee", Vector2(1900 + i * 10, 760 + i * 10))
			put("heavy", Vector2(1950, 800)); put("ranged", Vector2(2000, 780)); put("ranged", Vector2(2010, 790))
			var worst := 0
			var streak := {}
			var lined := {}
			for f in 900:
				if walk and f % 90 == 0:
					for a in ["move_left", "move_right", "move_up", "move_down"]: Input.action_release(a)
					Input.action_press(["move_left", "move_right", "move_up", "move_down"][(f / 90) % 4])
				await frames(1)
				p.hp = Combat.PLAYER_HP
				var all := monsters()
				for i in all.size():
					if absf(all[i].position.y - p.position.y) <= Combat.DEPTH_TOLERANCE: lined[i] = true
					for j in range(i + 1, all.size()):
						var key := i * 10 + j
						var close: bool = all[i].spacing(all[j]) < 0.6
						streak[key] = streak.get(key, 0) + 1 if close else 0
						if f > 60: worst = maxi(worst, streak[key])
			for a in ["move_left", "move_right", "move_up", "move_down"]: Input.action_release(a)
			check("7마리가 0.5초 넘게 겹쳐 서지 않음 %s %s" % [spot, "이동" if walk else "정지"], worst < 30, "최장 %.2fs, 라인을 맞춘 몬스터 %d" % [worst / 60.0, lined.size()])
