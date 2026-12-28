extends Node
## 단계 7(이슈 #15) 난이도: 타이틀에서 고르기, 배율 적용(몬스터·보스 체력, 받는 피해), 다시 시작해도 유지. 실패가 있으면 종료 코드 1.
const Difficulty := preload("res://data/difficulty_data.gd")
const Combat := preload("res://data/combat_data.gd")
const MData := preload("res://data/monster_data.gd")
const BData := preload("res://data/boss_data.gd")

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


func tap(id: String) -> void:
	for item in game.menu.items:
		if item.id != id: continue
		for down in [true, false]:
			var e := InputEventScreenTouch.new()
			e.index = 0; e.position = get_viewport().get_final_transform() * item.rect.get_center(); e.pressed = down
			Input.parse_input_event(e)
			await frames(2)
		break
	await frames(3)


## 지금 판에서 몬스터 체력, 보스 체력, 근접형 한 대의 피해를 잰다.
func measure() -> Dictionary:
	var m = game.run
	while get_tree().get_nodes_in_group("monsters").is_empty(): await frames(1)
	var out := {"melee": get_tree().get_nodes_in_group("monsters")[0].max_hp}
	m.player.invuln = 0.0
	m.player.take_hit(-1, MData.KINDS.melee.attack)
	out.damage = Combat.PLAYER_HP - m.player.hp
	m.rooms.load_room(3); m.rooms.phase = "entering"
	while m.rooms.phase != "fight": await frames(1)
	out.boss = m.rooms._boss.max_hp
	return out


func expected(id: String) -> Dictionary:
	var l: Dictionary = Difficulty.LEVELS[id]
	return {"melee": roundi(MData.KINDS.melee.hp * l.enemy_hp), "damage": roundi(MData.KINDS.melee.attack.damage * l.damage),
		"boss": roundi(BData.KINDS.boss.hp * l.enemy_hp)}


func _ready() -> void:
	game = load("res://scenes/game.tscn").instantiate()
	add_child(game)
	await frames(5)
	check("처음은 보통", Difficulty.current == "normal")
	await tap("start")
	var got := await measure()
	check("보통: 배율 없이 적용", got == expected("normal"), str(got))
	await key(KEY_ESCAPE)
	check("일시정지에서는 난이도를 못 바꿈", game.menu.items.all(func(i): return i.id != "difficulty"))
	await tap("title")
	await tap("difficulty")
	check("타이틀에서 터치로 쉬움", Difficulty.current == "easy" and game.menu.kind == "title" and game.run == null)
	await tap("start")
	got = await measure()
	check("쉬움: 체력과 피해가 줄어듦", got == expected("easy") and got.boss < BData.KINDS.boss.hp and got.damage < 40, str(got))
	await key(KEY_ESCAPE)
	await tap("restart")
	got = await measure()
	check("다시 시작해도 쉬움 유지", got == expected("easy"), str(got))
	await key(KEY_ESCAPE)
	await tap("title")
	await key(KEY_RIGHT)
	await key(KEY_ENTER)
	check("키보드로 다시 보통", Difficulty.current == "normal" and game.menu.kind == "title")
	print("RESULT ", "ALL PASS" if fails == 0 else "%d FAILED" % fails)
	get_tree().quit(1 if fails else 0)
