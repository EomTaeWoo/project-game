extends Node
## 단계 5(이슈 #11) 메뉴와 초기화: 일시정지·게임오버·재시작·타이틀, 키보드와 터치. 실패가 있으면 종료 코드 1.
const HudCheck := preload("res://tests/hud_check.gd")
const MData := preload("res://data/monster_data.gd")

var fails := 0
var game


func check(name: String, ok: bool, detail := "") -> void:
	if not ok: fails += 1
	print("PASS " if ok else "FAIL ", name, "  ", detail)


func frames(n: int) -> void:
	for i in n: await get_tree().physics_frame


func key(code: Key) -> void:
	for down in [true, false]:
		var e := InputEventKey.new()
		e.keycode = code; e.physical_keycode = code; e.pressed = down
		Input.parse_input_event(e)
		await frames(2)
	await frames(2)


func touch(index: int, pos: Vector2, down: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = index; e.position = get_viewport().get_final_transform() * pos; e.pressed = down
	Input.parse_input_event(e)
	await frames(2)


func click(pos: Vector2) -> void:
	for down in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT; e.position = get_viewport().get_final_transform() * pos; e.pressed = down
		Input.parse_input_event(e)
		await frames(2)
	await frames(2)


func center(id: String) -> Vector2:
	for item in game.menu.items:
		if item.id == id: return item.rect.get_center()
	return Vector2.ZERO


## 한 판의 상태 중 다음 판으로 새면 안 되는 것 전부
func snapshot() -> Dictionary:
	var m = game.run; var s = m.player.skills
	var held := []
	for a in ["move_left", "move_right", "move_up", "move_down", "attack", "skill_1", "skill_2", "skill_3", "skill_4", "awakening"]:
		if Input.is_action_pressed(a): held.append(a)
	return {"hp": m.player.hp, "mp": s.mp, "gauge": s.gauge, "cd": s.cooldowns.duplicate(), "skill": s.current,
		"state": m.player.state, "pos": m.player.position, "invuln": m.player.invuln, "combo": m.combo.count, "best": m.combo.best,
		"room": m.rooms.index, "phase": m.rooms.phase, "wave": m.rooms.wave, "monsters": get_tree().get_nodes_in_group("monsters").size(),
		"hazards": m.get_node("Hazards").get_child_count(), "effects": m.get_node("Effects").get_child_count(),
		"numbers": m.get_node("DamageNumbers").get_child_count(), "cutin": m.get_node("CutIn").get_child_count(),
		"sea": m.get_node("MoonSea").shown, "bar": m.get_node("HUD/BossBar").visible, "dim": m.get_node("ScreenDim").level,
		"go": m.get_node("HUD/GoSign").mode, "result": m.get_node("Result/ResultScreen").mode,
		"width": preload("res://scripts/room_config.gd").width, "young": m.rooms.elapsed < 0.3,
		"held": held, "scale": Engine.time_scale, "paused": get_tree().paused}


## 보스 2단계 한가운데처럼 모든 상태를 더럽힌다.
func dirty() -> void:
	var m = game.run
	m.rooms.load_room(3); m.rooms.phase = "entering"
	while m.rooms.phase != "fight": await frames(1)
	var boss = m.rooms._boss
	boss.hp = 1401
	boss.take_hit(5, 1, preload("res://data/combat_data.gd").COMBO[0], false, [])
	while boss.state != "idle": await frames(1)
	boss.start_pattern("flood")
	m.player.skills.mp = 100.0; m.player.skills.gauge = 100.0
	await key(KEY_R)
	await frames(80)
	await key(KEY_1)
	m.player.hp = 77; m.player.skills.gauge = 55.0; m.combo.register_hit(); m.combo.register_hit()
	await touch(0, Vector2(300, 820), true)
	var d := InputEventScreenDrag.new()
	d.index = 0; d.position = get_viewport().get_final_transform() * Vector2(420, 820)
	Input.parse_input_event(d)
	await touch(1, Vector2(1680, 850), true)


func differences(a: Dictionary, b: Dictionary) -> Array:
	return a.keys().filter(func(k): return a[k] != b[k]).map(func(k): return "%s %s→%s" % [k, a[k], b[k]])


func _ready() -> void:
	seed(5)
	game = load("res://scenes/game.tscn").instantiate()
	add_child(game)
	await frames(30)
	await key(KEY_ESCAPE)
	check("타이틀에서는 일시정지가 열리지 않음", game.menu.kind == "title" and not get_tree().paused)
	await key(KEY_ENTER)
	check("Enter로 시작", game.run != null and game.menu.kind == "")
	var fresh := snapshot()
	check("시작 상태", fresh.hp == preload("res://data/combat_data.gd").PLAYER_HP and fresh.mp == 100.0 and fresh.gauge == 0.0 and fresh.cd == [0.0, 0.0, 0.0, 0.0, 0.0])
	await pausing()
	await dirty()
	var used := snapshot()
	check("초기화 확인 전 상태가 실제로 더러움", differences(fresh, used).size() >= 14, str(differences(fresh, used)))
	await touch(2, game.run.touch.PAUSE_CENTER, true)
	await touch(2, game.run.touch.PAUSE_CENTER, false)
	check("패드·ATK를 누른 채 다른 손가락으로 일시정지", game.menu.kind == "pause" and get_tree().paused and snapshot().held.is_empty())
	await touch(3, center("restart"), true)
	await touch(3, center("restart"), false)
	var left := differences(fresh, snapshot())
	check("일시정지 → 재시작: 모든 상태 초기화", left.is_empty() and game.menu.kind == "", str(left))
	await touch(0, Vector2(420, 820), false)
	await touch(1, Vector2(1680, 850), false)
	await finish_slow(fresh)
	await gameover(fresh)
	print("RESULT ", "ALL PASS" if fails == 0 else "%d FAILED" % fails)
	get_tree().quit(1 if fails else 0)


func pausing() -> void:
	var m = game.run
	await frames(70)
	m.player.skills.mp = 50.0; m.player.skills.cooldowns[0] = 3.0
	for how in ["Esc", "P"]:
		await key(KEY_ESCAPE if how == "Esc" else KEY_P)
		var mon = get_tree().get_nodes_in_group("monsters")[0]
		var before := [m.player.skills.mp, m.player.skills.cooldowns[0], mon.position, m.rooms.elapsed]
		await key(KEY_Z)
		await frames(40)
		check("%s로 일시정지: 마나·쿨타임·몬스터·시간이 멈춤" % how, game.menu.kind == "pause"
			and before == [m.player.skills.mp, m.player.skills.cooldowns[0], mon.position, m.rooms.elapsed])
		check("멈춘 동안에도 HUD 일치", HudCheck.diff(m) == "", HudCheck.diff(m))
		await key(KEY_ESCAPE if how == "Esc" else KEY_P)
		await frames(5)
		check("%s로 재개" % how, game.menu.kind == "" and m.rooms.elapsed > before[3] and m.player.state == "free")
	await key(KEY_P)
	await key(KEY_DOWN)
	check("방향키로 메뉴 이동", game.menu.selected == 1)
	await key(KEY_UP)
	await key(KEY_SPACE)
	check("Space로 RESUME", game.menu.kind == "" and game.run == m)
	await key(KEY_P)
	await click(center("resume"))
	check("마우스로 RESUME", game.menu.kind == "" and not get_tree().paused)


## 느린 화면 도중 타이틀로 나가도 배속이 남지 않는가
func finish_slow(fresh: Dictionary) -> void:
	var m = game.run
	m.rooms.load_room(3); m.rooms.phase = "entering"
	while m.rooms.phase != "fight": await frames(1)
	m.rooms._boss.phase = 1
	m.rooms._boss.hp = 1
	m.rooms._boss.take_hit(5, 1, preload("res://data/combat_data.gd").COMBO[2], false, [])
	while m.rooms.phase != "finish": await frames(1)
	await key(KEY_P)
	check("느린 화면 중 일시정지", game.menu.kind == "pause" and Engine.time_scale < 1.0)
	await click(center("title"))
	check("타이틀로: 배속·일시정지 풀림", game.menu.kind == "title" and game.run == null and Engine.time_scale == 1.0 and not get_tree().paused)
	await key(KEY_ENTER)
	var left := differences(fresh, snapshot())
	check("타이틀 → 시작: 모든 상태 초기화", left.is_empty(), str(left))


func gameover(fresh: Dictionary) -> void:
	for how in ["키보드", "터치", "타이틀"]:
		await dirty()
		var m = game.run
		m.player.skills.cancel(); m.player.state = "free"; m.player.invuln = 0.0
		m.player.hp = 30
		m.player.take_hit(-1, MData.KINDS.melee.attack)
		check("체력 0 → 쓰러짐, 바로 끝나지는 않음", m.player.hp == 0 and m.player.state == "knockdown" and game.menu.kind == "")
		var n := 0
		while game.menu.kind == "" and n < 300:
			n += 1
			await frames(1)
		check("게임오버 화면", game.menu.kind == "gameover" and not game.menu.active() and m.player.hp == 0, "%.1fs 뒤, %s" % [n / 60.0, game.menu.stats])
		await key(KEY_ENTER)
		check("버튼이 뜨기 전 입력은 무시", game.menu.kind == "gameover" and game.run == m)
		while not game.menu.active(): await frames(1)
		await key(KEY_ESCAPE)
		check("게임오버에서는 일시정지가 열리지 않음", game.menu.kind == "gameover" and not get_tree().paused)
		if how == "키보드":
			await key(KEY_ENTER)
		else:
			var id := "restart" if how == "터치" else "title"
			var at := center(id)
			await touch(4, at, true)
			await touch(4, at, false)
			if how == "타이틀":
				check("게임오버 → 타이틀", game.menu.kind == "title" and game.run == null)
				await key(KEY_ENTER)
		var left := differences(fresh, snapshot())
		check("게임오버 → %s → 새 판: 모든 상태 초기화" % how, left.is_empty() and game.run != m, str(left))
		await touch(0, Vector2(420, 820), false)
		await touch(1, Vector2(1680, 850), false)
