extends Node
## 단계 5(이슈 #11) 한 판: 터치 이벤트만으로 타이틀 → 방 1~3 → 보스 → 보상 → 다시 하기 → 타이틀까지. 실패가 있으면 종료 코드 1.
## 도중 매 프레임 HUD가 그린 값과 실제 값을 비교한다.
const TouchBot := preload("res://tests/touch_bot.gd")
const HudCheck := preload("res://tests/hud_check.gd")

var fails := 0
var game
var bot
var watching = null      # HUD를 비교할 판
var compared := 0
var bad := []


func check(name: String, ok: bool, detail := "") -> void:
	if not ok: fails += 1
	print("PASS " if ok else "FAIL ", name, "  ", detail)


func frames(n: int) -> void:
	for i in n: await get_tree().physics_frame


func tap(pos: Vector2) -> void:
	for down in [true, false]:
		var e := InputEventScreenTouch.new()
		e.index = 0; e.position = get_viewport().get_final_transform() * pos; e.pressed = down
		Input.parse_input_event(e)
		await frames(2)


func tap_item(id: String) -> void:
	for item in game.menu.items:
		if item.id == id: await tap(item.rect.get_center())
	await frames(3)


## 게임이 이번 프레임의 HUD를 다 갱신한 뒤(process_priority)에 비교한다.
func _process(_d: float) -> void:
	if watching == null: return
	compared += 1
	var diff: String = HudCheck.diff(watching)
	if diff != "": bad.append(diff)


func _ready() -> void:
	process_priority = 100
	seed(11)
	game = load("res://scenes/game.tscn").instantiate()
	add_child(game)
	await frames(5)
	check("타이틀에서 시작", game.menu.kind == "title" and game.run == null)
	await tap_item("start")
	check("START 터치 → 방 1", game.run != null and game.menu.kind == "" and game.run.rooms.index == 0 and game.run.touch.visible)
	var main = game.run; var rooms = main.rooms; var p = main.player
	bot = TouchBot.new(main)
	var f := 0; var refills := 0; var best := 0; var seen := []
	watching = main
	while game.menu.kind == "" and f < 60 * 900:
		f += 1
		var key := "%d %s" % [rooms.index + 1, rooms.phase]
		if not seen.has(key): seen.append(key)
		bot.release()
		if rooms.phase == "fight": bot.play(f)
		elif rooms.phase == "cleared": bot.press("move_right")
		bot.flush()
		await get_tree().process_frame
		best = maxi(best, main.combo.count)
		if rooms.phase != "reward" and bot.top_up(): refills += 1
	watching = null
	check("터치만으로 방 1 → 보스 → 보상 화면", game.menu.kind == "result" and rooms.phase == "reward",
		"%.0fs, 체력 보충 %d, %s" % [f / 60.0, refills, seen])
	check("HUD 수치가 매 프레임 실제 값과 일치", bad.is_empty(), "%d프레임 비교 %s" % [compared, bad.slice(0, 3)])
	check("보상 화면의 시간과 최대 콤보", main.get_node("Result/ResultScreen").best_combo == best and best > 5
		and absf(main.get_node("Result/ResultScreen").elapsed - rooms.elapsed) < 0.01 and rooms.elapsed > 30.0,
		"%.0fs, 콤보 %d" % [rooms.elapsed, best])
	check("버튼은 보상이 다 나온 뒤에 뜬다", not game.menu.active())
	while not game.menu.active(): await frames(1)
	await tap_item("restart")
	check("다시 하기 → 새 판 방 1", game.run != null and is_instance_valid(game.run) and not is_instance_valid(main)
		and game.run.rooms.index == 0 and game.menu.kind == "" and game.run.rooms.elapsed < 0.3)
	await frames(90)
	check("다시 시작한 판이 진행됨", get_tree().get_nodes_in_group("monsters").size() == 2)
	await tap(game.run.touch.PAUSE_CENTER)
	await tap_item("title")
	check("일시정지 → 타이틀", game.menu.kind == "title" and game.run == null and not get_tree().paused)
	print("RESULT ", "ALL PASS" if fails == 0 else "%d FAILED" % fails)
	get_tree().quit(1 if fails else 0)
