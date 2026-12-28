extends Node
## 단계 2(이슈 #5) 헤드리스 확인. 항목마다 PASS/FAIL을 출력하고, 실패가 있으면 종료 코드 1.
const Data := preload("res://data/skill_data.gd")
const Fx := preload("res://scripts/fx.gd")

var main; var p; var far; var mid; var near; var combo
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


## 모두 제자리로 돌리고 자원을 채운다.
func reset() -> void:
	while p.state != "free":
		await frames(1)
	await frames(60)
	for d in [far, mid, near]:
		d.attacks = false
		d.state = "idle"; d.hp = d.max_hp; d.height = 0.0; d._vz = 0.0; d._kb_remaining = 0.0; d.hitstop = 0.0
	p.skills.mp = 100.0
	p.skills.cooldowns.fill(0.0)
	p.skills.gauge = 0.0
	far.position = Vector2(3000, 600); mid.position = Vector2(3200, 600); near.position = Vector2(3400, 600)
	p.position = Vector2(1000, 780)
	combo.count = 0
	p._set_facing(1)
	await frames(2)


func _ready() -> void:
	seed(7)
	main = load("res://tests/training_room.tscn").instantiate()
	add_child(main)
	await frames(2)
	p = main.get_node("World/Player"); combo = main.get_node("HUD/ComboCounter")
	far = main.get_node("World/DummyFar"); mid = main.get_node("World/DummyMid"); near = main.get_node("World/DummyNear")
	await common()
	await flame()
	await shell()
	await shock()
	await crescent()
	await awakening()
	await touch()
	print("RESULT ", "ALL PASS" if fails == 0 else "%d FAILED" % fails)
	get_tree().quit(1 if fails else 0)


func common() -> void:
	await reset()
	for i in 4:
		await reset()
		var s: Dictionary = Data.SKILLS[i]
		var seen := []
		var n := 0
		Input.action_press("move_right")
		await tap(s.action)
		while p.state == "skill":
			if p.skills.phase() != "" and not seen.has(p.skills.phase()): seen.append(p.skills.phase())
			n += 1
			await frames(1)
		Input.action_release("move_right")
		var want: float = s.startup + s.active + s.recovery
		check("%s 선딜→발동→후딜" % s.name, seen == ["startup", "active", "recovery"] and absf((n + 2) / 60.0 - want) < 0.07,
			"%s %.2fs (설정 %.2fs)" % [seen, (n + 2) / 60.0, want])
		check("%s 마나 소모와 쿨타임" % s.name, p.skills.mp < 100.0 and p.skills.cooldowns[i] > 0.0,
			"mp=%.0f cd=%.1f" % [p.skills.mp, p.skills.cooldowns[i]])
		var mp_before: float = p.skills.mp
		await tap(s.action)
		await frames(3)
		check("%s 쿨타임 중 발동 안 함" % s.name, p.state == "free" and p.skills.mp >= mp_before)
	await reset()
	p.skills.mp = 5.0
	await tap("skill_1")
	check("마나 부족이면 발동 안 함", p.state == "free")
	await reset()
	var x: float = p.position.x
	Input.action_press("skill_4")   # 계속 누르고 있어도 한 번만
	Input.action_press("move_right")
	await frames(20)
	check("스킬 중 이동 불가", p.position.x == x)
	p.skills.cooldowns.fill(0.0)
	await frames(40)
	check("누르고 있어도 한 번만 발동", p.state == "free")
	Input.action_release("skill_4"); Input.action_release("move_right")
	await reset()                    # 기본공격 후딜을 스킬로 끊기
	await tap("attack")
	await tap("skill_4")
	await frames(12)
	check("기본공격 타격 뒤 스킬로 연결", p.state == "skill")
	Input.action_press("skill_3")
	await frames(1)
	Input.action_release("skill_3")
	while p.skills.mp > 1.0: p.skills.mp = 0.0
	await frames(60)
	check("마나 자연 회복", p.skills.mp > 5.0, "1초 뒤 %.1f" % p.skills.mp)


func flame() -> void:
	await reset()
	far.position = Vector2(1300, 780); mid.position = Vector2(1300, 880); near.position = Vector2(800, 780)
	far.facing = -1
	await tap("skill_1")
	await frames(100)
	var hits: int = combo.count
	check("FLAME 다단히트", hits == 10 and far.hp < 400, "%d타, hp 400→%d" % [hits, far.hp])
	check("FLAME 깊이 100 어긋난 적·뒤쪽 적은 안 맞음", mid.hp == 400 and near.hp == 400)
	check("FLAME 타격으로 게이지 충전", p.skills.gauge > 0.0, "%.1f" % p.skills.gauge)
	await reset()
	far.position = Vector2(1080, 830); mid.position = Vector2(1420, 840)
	await tap("skill_1")
	await frames(60)
	check("FLAME 부채꼴: 깊이 50~60은 가까우면 빗나가고 멀면 맞음", far.hp == 400 and mid.hp < 400)
	await reset()
	near.position = Vector2(800, 780)
	await tap("skill_1")
	await frames(20)
	Input.action_press("move_left")
	await frames(30)
	check("FLAME 도중 방향 전환", p.facing == -1 and near.hp < 400 and p.position.x == 1000.0)
	Input.action_release("move_left")


func shell() -> void:
	await reset()
	far.position = Vector2(1500, 780); mid.position = Vector2(1680, 840); near.position = Vector2(1500, 960)
	await tap("skill_2")
	var peak := 0.0
	for i in 90:
		peak = maxf(peak, main._shake)
		await frames(1)
	check("BLAST 원 안의 적 각 1타 + 다운", combo.count == 2 and far.state in ["down", "getup", "knockdown"]
		and mid.state in ["down", "getup", "knockdown"], "%d타 %s %s" % [combo.count, far.state, mid.state])
	check("BLAST 원 밖(깊이 180)은 안 맞음", near.hp == 400)
	check("BLAST 화면 흔들림 6~12px 후 멈춤", peak >= 6.0 and peak <= 12.0 and main._shake == 0.0, "최대 %.1f" % peak)
	for i in 6: main.add_shake(12.0)
	check("흔들림 누적 상한", main._shake == Data.SHAKE_MAX, "%.0f" % main._shake)
	for i in 12: Fx.explosion(get_tree(), Vector2(1000, 700), 280.0, 60)
	check("파티클 총량 상한", Fx.live_particles(get_tree()) <= Data.PARTICLE_BUDGET, str(Fx.live_particles(get_tree())))
	await reset()
	check("폭발 이펙트가 남지 않음", main.get_node("Effects").get_child_count() == 0, str(main.get_node("Effects").get_child_count()))


func shock() -> void:
	await reset()
	far.position = Vector2(1200, 780); mid.position = Vector2(800, 800); near.position = Vector2(1500, 780)
	await tap("skill_3")
	var top := 0.0
	var air := false
	for i in 40:
		top = maxf(top, far.height)
		air = air or far.state == "airborne"
		await frames(1)
	check("SHOCK 앞뒤 모두 맞고 떠오름", far.hp < 400 and mid.hp < 400 and air and top > 100.0, "최고 %.0fpx" % top)
	check("SHOCK 범위 밖은 안 맞음", near.hp == 400)
	await frames(40)
	check("SHOCK 떨어지면 다운", far.state in ["down", "getup"], far.state)
	await reset()
	far.position = Vector2(1200, 780)
	await tap("skill_3")
	while far.state != "airborne": await frames(1)
	var hp: int = far.hp
	while p.state != "free": await frames(1)
	await tap("skill_1")
	await frames(20)
	check("띄운 적에게 추가타", far.hp < hp)


func crescent() -> void:
	await reset()
	far.position = Vector2(1300, 780); mid.position = Vector2(1600, 800); near.position = Vector2(1450, 840)
	mid.state = "windup"; mid.state_time = 0.0
	far.facing = 1
	await tap("skill_4")
	var tags := {}
	for i in 60:
		for n in main.get_node("DamageNumbers").get_children(): tags[n.text] = true
		await frames(1)
	far.facing = -1
	check("CRESCENT 같은 라인 관통, 각 1타", combo.count == 2 and far.hp < 400 and mid.hp < 400, "%d타" % (combo.count))
	check("CRESCENT 깊이 60 어긋난 적은 안 맞음", near.hp == 400)
	check("스킬에도 Counter / Back Attack 적용", tags.has("Counter") and tags.has("Back Attack"))
	await reset()
	far.position = Vector2(930, 780)
	await tap("skill_4")
	await frames(40)
	check("CRESCENT 바로 뒤의 적은 안 맞음", far.hp == 400)
	await reset()
	far.position = Vector2(1000, 781)
	await tap("skill_2")
	await frames(40)
	check("BLAST 겹쳐 선 적에게도 바로 터짐", far.hp < 400)


func awakening() -> void:
	await reset()
	p.skills.gauge = 99.0
	await tap("awakening")
	check("AWAKEN 게이지가 덜 차면 발동 안 함", p.state == "free")
	await reset()
	far.position = Vector2(1300, 600); mid.position = Vector2(400, 960); near.position = Vector2(3400, 780)
	far.state = "down"; far.state_time = 0.0
	p.skills.gauge = 100.0
	await tap("awakening")
	check("AWAKEN 게이지 소모", p.skills.gauge == 0.0)
	var dim = main.get_node("ScreenDim")
	await frames(40)
	check("AWAKEN 컷신: 암전 + 컷인, 아직 타격 없음", dim.level == 1.0 and main.get_node("CutIn").get_child_count() == 1 and mid.hp == 400)
	await frames(20)
	check("AWAKEN 폭발: 화면 안 전원(넘어진 적 포함) 타격", far.hp < 400 and mid.hp < 400, "%d %d" % [far.hp, mid.hp])
	check("AWAKEN 화면 밖은 안 맞음", near.hp == 400)
	check("AWAKEN 히트스톱 120ms", p.hitstop > 0.05 or mid.hitstop > 0.05)
	var n := 0
	while (p.state != "free" or dim.level > 0.0) and n < 200:
		n += 1
		await frames(1)
	check("AWAKEN 복귀: 암전 해제, 밝기 원상태", dim.level == 0.0 and not dim.visible and main.get_node("World").modulate == Color.WHITE
		and main.get_node("CutIn").get_child_count() == 0, "폭발 후 %.2fs" % (n / 60.0))
	var x: float = p.position.x
	Input.action_press("move_right")
	await frames(5)
	Input.action_release("move_right")
	check("AWAKEN 뒤 바로 조작", p.position.x > x)
	await reset()                    # 날아가던 폭발탄이 컷신 중에 터져도 적은 멈춰 있어야 한다
	p.skills.gauge = 100.0
	far.position = Vector2(1750, 780)
	await tap("skill_2")
	while p.state != "free": await frames(1)
	await tap("awakening")
	while far.hp == 400 and p.skills.time < 0.9: await frames(1)
	var hit_in_cutscene: bool = p.skills.time < 0.8
	await frames(8)
	check("AWAKEN 컷신 중 맞은 적도 멈춤 유지", hit_in_cutscene and far.hitstop > 0.0 and far.height == 0.0, "%.2f" % far.hitstop)


func touch_at(idx: int, pos: Vector2, down: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = idx; e.position = get_viewport().get_final_transform() * pos; e.pressed = down
	Input.parse_input_event(e)


func touch() -> void:
	var tc = main.get_node("TouchControls")
	for i in 5:
		await reset()
		p.skills.gauge = 100.0
		touch_at(0, Vector2(300, 820), true)   # 왼쪽 패드를 잡은 채로
		touch_at(1, tc.SKILL_CENTERS[i], true)
		await frames(3)
		var ok: bool = p.skills.current == i
		touch_at(1, tc.SKILL_CENTERS[i], false)
		touch_at(0, Vector2(300, 820), false)
		await frames(2)
		check("터치 버튼 %s" % Data.SKILLS[i].name, ok and not Input.is_action_pressed(Data.SKILLS[i].action))
