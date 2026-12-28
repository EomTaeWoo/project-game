extends Node
## 단계 4(이슈 #9) 보스방 확인: 실제 입력만 쓰는 봇이 보스를 잡고 보상 화면까지 간다. 실패가 있으면 종료 코드 1.
const Bot := preload("res://tests/bot.gd")

var fails := 0


func check(name: String, ok: bool, detail := "") -> void:
	if not ok:
		fails += 1
	print("PASS " if ok else "FAIL ", name, "  ", detail)


func _ready() -> void:
	for s in [1, 2, 3]:
		await run(s)
	print("RESULT ", "ALL PASS" if fails == 0 else "%d FAILED" % fails)
	get_tree().quit(1 if fails else 0)


func run(s: int) -> void:
	seed(s)
	var main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await get_tree().physics_frame
	var p = main.get_node("World/Player"); var rooms = main.get_node("Rooms"); var bot := Bot.new(main)
	rooms.load_room(3)
	rooms.phase = "entering"
	var f := 0
	var hurt := 0
	var refills := 0
	var last_hp: int = p.hp
	var seen := []
	var patterns := {}
	var boss = null
	while rooms.phase != "reward" and f < 60 * 300:
		f += 1
		if not seen.has(rooms.phase): seen.append(rooms.phase)
		if rooms.phase == "intro": boss = rooms._boss
		if rooms.phase == "fight" and is_instance_valid(boss):
			bot.play(f)
			if boss.state == "windup": patterns["%d %s" % [boss.phase + 1, boss.pattern]] = true
		else:
			bot.release()
		await get_tree().physics_frame
		if p.hp < last_hp: hurt += last_hp - p.hp
		if bot.top_up(): refills += 1
		last_hp = p.hp
	bot.release()
	check("봇이 보스를 잡고 보상 화면까지 (시드 %d)" % s, rooms.phase == "reward" and seen == ["entering", "intro", "fight", "finish", "clear"],
		"%.0fs, 받은 피해 %d, 체력 보충 %d, 본 패턴 %s" % [f / 60.0, hurt, refills, patterns.keys()])
	main.free()
	await get_tree().physics_frame
