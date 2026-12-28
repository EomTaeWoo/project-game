extends Node
## 단계 7(이슈 #15) 밸런스 측정: 사람처럼 늦고 실수하는 봇(human_bot.gd)이 체력 보충 없이 한 판을 끝까지 한다.
## 방별 시간·맞은 횟수·받은 피해·스킬 사용 횟수를 줄마다 "RUN {json}"으로 출력한다.
## 여러 판을 나눠 돌리고 합쳐서 판정하는 것은 tools/balance.py가 한다.
## 사용법: godot ... res://tests/stage7_balance.tscn -- <실력> <첫 시드> <판 수> [easy]
const Difficulty := preload("res://data/difficulty_data.gd")
const HumanBot := preload("res://tests/human_bot.gd")


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 3: Difficulty.current = args[3]
	for i in int(args[2]):
		await run(args[0], int(args[1]) + i)
	get_tree().quit()


func run(profile: String, s: int) -> void:
	seed(s)
	var main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await get_tree().physics_frame
	var p = main.player; var rooms = main.rooms
	var bot := HumanBot.new(main, profile, s)
	var room := [0.0, 0.0, 0.0, 0.0]; var hits := [0, 0, 0, 0]; var hurt := [0, 0, 0, 0]
	var skills := [0, 0, 0, 0, 0]; var last_hp: int = p.hp; var last_skill := -1; var wait := 0.0
	var dt := 1.0 / 60.0; var left := 60 * 900
	while not rooms.is_over() and left > 0:
		left -= 1
		bot.release()
		if rooms.phase == "fight":
			bot.fight(dt); wait = 0.0
		elif rooms.phase == "cleared":
			wait += dt
			if wait > bot.o.idle: bot.press("move_right")
		await get_tree().physics_frame
		if not rooms.phase in ["finish", "clear"]: room[rooms.index] += dt
		if p.hp < last_hp:
			hits[rooms.index] += 1; hurt[rooms.index] += last_hp - p.hp
		last_hp = p.hp
		if p.skills.current != last_skill and p.skills.current >= 0: skills[p.skills.current] += 1
		last_skill = p.skills.current
	bot.release()
	print("RUN ", JSON.stringify({"profile": profile, "difficulty": Difficulty.current, "seed": s, "clear": rooms.phase == "reward", "time": rooms.elapsed,
		"room": room, "hits": hits, "hurt": hurt, "skills": skills, "hp": p.hp, "died_in": rooms.index + 1}))
	main.free()
	await get_tree().physics_frame
