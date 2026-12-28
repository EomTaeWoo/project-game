extends Node
## 단계 4(이슈 #9) 네임드·보스 확인. 항목마다 PASS/FAIL, 실패가 있으면 종료 코드 1.
const BData := preload("res://data/boss_data.gd")
const RData := preload("res://data/room_data.gd")
const Combat := preload("res://data/combat_data.gd")
const Skill := preload("res://data/skill_data.gd")
const Room := preload("res://scripts/room_config.gd")

var main; var p; var rooms; var bar; var hazards; var sea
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


func reset(pos := Vector2(1200, 780)) -> void:
	for m in monsters(): m.free()
	for g in ["effects", "hazards"]:
		for n in get_tree().get_first_node_in_group(g).get_children(): n.free()
	while p.state != "free": await frames(1)
	p.hp = Combat.PLAYER_HP; p.invuln = 0.0; p.hitstop = 0.0
	p.skills.mp = 100.0; p.skills.cooldowns.fill(0.0); p.skills.gauge = 0.0
	p.position = pos; p._set_facing(1)
	await frames(2)


## 등장이 끝난 네임드·보스를 세운다. still = true면 스스로 걷거나 공격하지 않는다.
func put(kind: String, pos: Vector2, still := true, phase := 0) -> Node2D:
	var m = rooms._spawn(kind, "portal", Vector2.ZERO)
	m.position = pos
	m._to_idle()
	m.phase = phase
	m.cooldown = 999.0 if still else 0.0
	if still:
		m.data = m.data.duplicate(true)
		for ph in m.data.phases: ph.speed = Vector2.ZERO
	return m


func _ready() -> void:
	seed(11)
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	p = main.get_node("World/Player"); rooms = main.get_node("Rooms"); bar = main.get_node("HUD/BossBar")
	hazards = main.get_node("Hazards"); sea = main.get_node("MoonSea")
	rooms.phase = "off"
	main.set_room_width(2400.0)
	await frames(2)
	await bars()
	await no_holding()
	for kind in BData.KINDS:
		for ph in BData.KINDS[kind].phases.size():
			for which in BData.KINDS[kind].phases[ph].patterns:
				await pattern(kind, ph, which)
	await flood_reach()
	await summon()
	await phase_two()
	await intro_and_clear()
	print("RESULT ", "ALL PASS" if fails == 0 else "%d FAILED" % fails)
	get_tree().quit(1 if fails else 0)


func bars() -> void:
	for kind in ["named", "boss"]:
		await reset()
		check("%s: 없을 때는 체력바 숨김" % kind, not bar.visible)
		var m = put(kind, Vector2(1320, 780))
		await frames(2)
		check("%s: 이름과 100%%" % kind, bar.visible and bar.title == BData.KINDS[kind].title and bar.percent() == 100, bar.title)
		var bad := []
		for i in 12:     # 실제 타격으로 줄인 체력과 표시가 매번 같은지
			p.position.x = 1200.0   # 공격마다 조금씩 나아가므로 제자리로
			await tap("attack")
			await frames(30)
			var want := ceili(100.0 * m.hp / m.max_hp)
			if bar.percent() != want or absf(bar.ratio - float(m.hp) / m.max_hp) > 0.0001: bad.append([m.hp, bar.percent()])
		check("%s: 때릴 때마다 바와 %%가 체력과 일치" % kind, bad.is_empty() and m.hp < m.max_hp, "hp %d/%d → %d%% %s" % [m.hp, m.max_hp, bar.percent(), bad])
		m.hp = 1
		p.position.x = 1200.0
		await frames(2)
		check("%s: 체력 1이면 0%%가 아니라 1%%" % kind, bar.percent() == 1)
		await tap("attack")
		await frames(12)
		check("%s: 쓰러지면 0%%" % kind, bar.percent() == 0 and bar.visible)
		await frames(200)
		check("%s: 사라진 뒤 체력바 숨김" % kind, not bar.visible and monsters().is_empty())


func no_holding() -> void:
	for kind in ["named", "boss"]:
		await reset()
		var m = put(kind, Vector2(1330, 780))
		var x: float = m.position.x
		var bad := []
		var missed := []
		var stun := 0
		var longest := 0
		for action in ["attack", "skill_1", "skill_2", "skill_3", "skill_4", "awakening"]:
			while p.state != "free": await frames(1)
			p.skills.mp = 100.0; p.skills.cooldowns.fill(0.0); p.skills.gauge = 100.0
			m.hp = m.max_hp
			await tap(action)
			for i in 130:
				if m.state in ["airborne", "knockdown", "down", "getup"] or m.height > 0.0: bad.append(action)
				if m.state != "hitstun": stun = 0
				elif m.hitstop <= 0.0: stun += 1     # 각성기의 히트스톱(0.1초)은 경직과 따로 본다
				longest = maxi(longest, stun)
				await frames(1)
			if m.hp == m.max_hp: missed.append(action)
		check("%s: 기본공격·스킬·각성기에 띄우기·다운·넉백 없음" % kind, bad.is_empty() and missed.is_empty() and m.position.x == x, "%s %s" % [bad, missed])
		check("%s: 경직은 짧게만" % kind, longest > 0 and longest <= 12, "최장 %.2fs" % (longest / 60.0))
		m.start_pattern("charge")
		await frames(5)
		var hit: Dictionary = Skill.SKILLS[Skill.SHOCK].hit
		m.take_hit(10, 1, hit, false, [])
		await frames(1)
		check("%s: 예고 중에는 끊기지 않음" % kind, m.state == "windup" and hazards.get_child_count() == 1)


## 장판이 뜬 순간부터 맞을 때까지의 시간, 테두리 바로 안(맞음)과 바로 밖(안 맞음).
func pattern(kind: String, ph: int, which: String) -> void:
	var tag := "%s %d단계 %s" % [kind, ph + 1, which]
	var params: Dictionary = BData.KINDS[kind].phases[ph].patterns[which]
	await reset()
	var m = put(kind, Vector2(700, 780), true, ph)
	m.start_pattern(which)
	await frames(1)
	var zone = hazards.get_child(0)
	var shape := {"slam": "ellipse", "charge": "rect", "chain": "ellipse", "flood": "flood"}
	check(tag + ": 붉은 장판 예고", zone.shape == shape[which] and hazards.z_index == -5 and m.state == "windup", zone.shape)
	if which == "charge": p.position = Vector2(760, 780)   # 돌진이 가장 먼저 닿는 자리
	var first = zone.get_instance_id()
	var t := 1
	while p.hp == Combat.PLAYER_HP and t < 400:
		t += 1
		if which == "flood": p.position = Vector2(zone.position.x, 594.0 if zone.position.y > 780.0 else 972.0)
		await frames(1)
	check(tag + ": 예고 후 0.8초 이상 지나 타격", t / 60.0 >= BData.WARN_MIN and t < 400 and p.hp == Combat.PLAYER_HP - params.attack.damage,
		"%.2fs, 피해 %d" % [t / 60.0, Combat.PLAYER_HP - p.hp])
	var hits := {}
	for where in ["안", "밖"]:
		hits[where] = 0
		for i in 8:     # 테두리 여덟 방향
			await reset()
			m = put(kind, Vector2(700, 780), true, ph)
			m.start_pattern(which)
			await frames(1)
			zone = hazards.get_child(0)
			first = zone
			var spot := edge_spot(zone, i, 0.97 if where == "안" else 1.03)
			while is_instance_valid(first) and not first.is_queued_for_deletion():
				p.position = spot      # 첫 장판만 본다(연쇄의 나머지는 다른 자리에 깔린다)
				await frames(1)
				if m.state == "windup" and m.pattern == "chain" and m._laid > 1: break
			if which == "chain":      # 연쇄: 남은 장판도 모두 밖으로 비켜서 본다
				while m.state == "windup":
					if where == "밖": p.position = outside_all(spot)
					elif is_instance_valid(first): p.position = spot
					await frames(1)
			await frames(1)
			if p.hp < Combat.PLAYER_HP: hits[where] += 1
	check(tag + ": 테두리 안쪽은 맞고 바깥은 안 맞음", hits["안"] == 8 and hits["밖"] == 0, str(hits))


func edge_spot(zone: Node2D, i: int, k: float) -> Vector2:
	match zone.shape:
		"rect":     # 위·아래 테두리를 따라 여덟 곳
			return zone.position + Vector2(zone.length * (0.1 + 0.25 * (i / 2)), zone.depth * k * (1.0 if i % 2 == 0 else -1.0))
		"flood":    # 안전지대 테두리: 안쪽이 안전이므로 뒤집는다
			return zone.position + Vector2.from_angle(TAU * i / 8.0) * zone.radius * (2.0 - k)
	return zone.position + Vector2.from_angle(TAU * i / 8.0) * zone.radius * k


func outside_all(from: Vector2) -> Vector2:
	for dx in [0, 240, -240, 480, -480, 720]:
		var at := Vector2(clampf(from.x + dx, 48, 2352), from.y)
		var free := true
		for z in hazards.get_children(): free = free and (z.is_queued_for_deletion() or not z.contains(at))
		if free: return at
	return from


## 광역: 0.5초 늦게 반응해도 실제 이동 속도로 안전지대에 닿는지, 벨트 모서리를 포함해 여러 자리에서.
func flood_reach() -> void:
	var worst := 99.0
	var hurt := 0
	var seen := true
	var spots := [Vector2(48, 594), Vector2(48, 972), Vector2(2352, 594), Vector2(2352, 972), Vector2(1200, 594), Vector2(1200, 972)]
	for i in 30:
		await reset(spots[i % spots.size()])
		await frames(60)      # 카메라가 따라올 시간
		var m = put("boss", Vector2(1200, 780), true, 1)
		m.start_pattern("flood")
		await frames(30)
		var zone = hazards.get_child(0)
		var cam: float = main.camera.get_screen_center_position().x
		seen = seen and absf(zone.position.x - cam) + zone.radius.x < 970.0
		var spare := -1.0
		while m.state == "windup":
			for a in ["move_left", "move_right", "move_up", "move_down"]: Input.action_release(a)
			if zone.contains(p.position):
				var to: Vector2 = zone.position - p.position
				if absf(to.x) > 10.0: Input.action_press("move_right" if to.x > 0.0 else "move_left")
				if absf(to.y) > 10.0: Input.action_press("move_down" if to.y > 0.0 else "move_up")
			elif spare < 0.0:
				spare = m._params.warn - m._zones[0].time
			await frames(1)
		for a in ["move_left", "move_right", "move_up", "move_down"]: Input.action_release(a)
		worst = minf(worst, spare)
		if p.hp < Combat.PLAYER_HP: hurt += 1
	check("광역: 0.5초 늦게 움직여도 걸어서 안전지대에 닿음(30회)", hurt == 0 and worst > 0.0, "가장 빠듯할 때 %.2fs 남음" % worst)
	check("광역: 안전지대가 늘 화면 안에 있음", seen)


func summon() -> void:
	await reset()
	var last: Array = RData.ROOMS[2].waves.back()
	check("네임드는 방 3 마지막에 배치", last.size() == 1 and last[0][0] == "named")
	var m = put("named", Vector2(1500, 780), false)
	m.hp = int(m.max_hp * 0.62)
	for i in 400:
		p.invuln = 1.0
		await frames(1)
	check("네임드: 체력 60% 위에서는 소환 안 함", monsters().size() == 1)
	m.hp = int(m.max_hp * 0.6)
	var most := 0
	for i in 900:
		p.invuln = 1.0
		await frames(1)
		most = maxi(most, monsters().size())
		for other in monsters():
			if other != m and other.state == "idle": other.hp = 0; other.queue_free()
	check("네임드: 60% 이하에서 잡몹 2마리를 한 번만 소환", m.summoned and most == 3 and monsters().size() == 1)


func phase_two() -> void:
	await reset()
	rooms.load_room(3)
	rooms.phase = "off"
	p.set_physics_process(true)
	var m = rooms._spawn("boss", "portal", Vector2(420, 780))
	rooms._boss = m
	m.phase_changed.connect(rooms._on_phase_changed)
	m._to_idle(); m.cooldown = 999.0
	var hit: Dictionary = Combat.COMBO[0]
	m.take_hit(m.hp - (m.max_hp / 2 + 1), 1, hit, false, [])
	await frames(2)
	check("체력이 절반보다 1 많으면 아직 1단계", m.phase == 0 and not sea.visible, "hp %d/%d" % [m.hp, m.max_hp])
	m.start_pattern("slam")
	await frames(50)
	m.take_hit(1, 1, hit, false, [])
	await frames(1)
	check("정확히 50%에서 2단계 전환: 쓰던 패턴과 장판이 사라짐", m.phase == 1 and m.state == "transition"
		and hazards.get_children().all(func(z): return z.is_queued_for_deletion()), "hp %d/%d" % [m.hp, m.max_hp])
	check("전환 중 무적 + 컷인", not m.can_be_hit(true) and main.get_node("CutIn").get_child_count() == 1)
	await frames(20)
	var mid: float = sea.level
	await frames(50)
	check("배경이 1초에 걸쳐 달빛 바다로", sea.visible and mid > 0.1 and mid < 0.6 and sea.level == 1.0, "0.35초 뒤 %.2f" % mid)
	var used := []
	for i in 3600:
		p.invuln = 1.0
		await frames(1)
		if m.state == "windup" and (used.is_empty() or used.back() != m.pattern): used.append(m.pattern)
		if used.size() >= 8: break
	check("2단계 첫 패턴은 광역, 이후 네 패턴을 모두 사용", used[0] == "flood" and ["slam", "charge", "chain", "flood"].all(func(x): return used.has(x)), str(used))
	var a: Dictionary = BData.KINDS.boss.phases[0].patterns
	var b: Dictionary = BData.KINDS.boss.phases[1].patterns
	check("2단계 패턴은 더 빠르고 넓다", b.slam.warn < a.slam.warn and b.slam.radius > a.slam.radius and b.charge.speed > a.charge.speed
		and b.charge.depth > a.charge.depth and b.chain.count > a.chain.count and b.chain.gap < a.chain.gap)


func intro_and_clear() -> void:
	await reset()
	rooms.load_room(2)
	rooms.wave = 99
	rooms.phase = "fight"
	await frames(2)
	check("방 3 클리어 후 GO", main.get_node("HUD/GoSign").mode == "go" and not sea.visible)
	p.position.x = Room.width - 60.0
	while rooms.phase != "intro": await frames(1)
	await frames(30)
	var m = monsters()[0]
	var x: float = p.position.x
	Input.action_press("move_right")
	check("보스 등장: 암전 + 이름 컷인", main.get_node("ScreenDim").level == 1.0 and main.get_node("CutIn").get_child_count() == 1 and m.kind == "boss")
	var t := 30
	while rooms.phase == "intro":
		t += 1
		await frames(1)
	check("등장 연출이 끝나야 움직이고 싸움이 시작됨", p.position.x - x < 20.0 and rooms.phase == "fight", "%.1fs" % (t / 60.0))
	await frames(5)
	Input.action_release("move_right")
	check("전투 시작과 함께 체력바 표시", bar.visible and bar.percent() == 100)
	m.phase = 1
	m.hp = 1
	m.start_pattern("chain")
	await frames(20)
	m.take_hit(5, 1, Combat.COMBO[0], false, [])
	await frames(3)
	check("처치 순간 느린 화면, 남은 장판 제거", Engine.time_scale < 0.5 and rooms.phase == "finish" and hazards.get_child_count() == 0, "x%.2f" % Engine.time_scale)
	t = 0
	while rooms.phase == "finish":
		t += 1
		await frames(1)
	var result = main.get_node("Result/ResultScreen")
	check("속도 복귀 + MISSION Clear", Engine.time_scale == 1.0 and result.visible and result.mode == "clear", "느린 화면 %.1fs" % (t / 60.0))
	t = 0
	while result.mode == "clear" and t < 600:
		t += 1
		await frames(1)
	check("이어서 보상 화면", result.mode == "reward" and result.visible and rooms.phase == "reward", "%.1fs 뒤, 보상 %d개" % [t / 60.0, BData.REWARDS.size()])
