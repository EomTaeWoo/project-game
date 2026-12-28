extends Node
## 단계 3(이슈 #7) 방 진행 확인: 실제 입력만으로 조작하는 봇이 방 3개를 차례로 클리어하고 보스방에 들어간다.
## 몬스터 체력·플레이어 체력은 게임 값 그대로 쓴다. 실패가 있으면 종료 코드 1.
const RData := preload("res://data/room_data.gd")
const Combat := preload("res://data/combat_data.gd")
const Room := preload("res://scripts/room_config.gd")
const Bot := preload("res://tests/bot.gd")
const ROOMS := 3   # 4번째 방(보스방)은 stage4_run이 확인한다

var main; var p; var rooms; var bot
var fails := 0


func check(name: String, ok: bool, detail := "") -> void:
	if not ok:
		fails += 1
	print("PASS " if ok else "FAIL ", name, "  ", detail)


func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _ready() -> void:
	seed(7)
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await frames(2)
	p = main.get_node("World/Player"); rooms = main.get_node("Rooms"); bot = Bot.new(main)
	var go = main.get_node("HUD/GoSign"); var cam = main.get_node("Camera2D")
	for i in ROOMS:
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
		var refills := 0
		var last_hp: int = p.hp
		var kinds := {}
		while rooms.phase == "fight" and f < 60 * 180:
			f += 1
			bot.play(f)
			await frames(1)
			for m in get_tree().get_nodes_in_group("monsters"): kinds[m.kind] = true
			if p.hp < last_hp: hurt += last_hp - p.hp
			if bot.top_up(): refills += 1
			last_hp = p.hp
		bot.release()
		check("방 %d 클리어" % (i + 1), rooms.phase == "cleared", "%.0fs, 받은 피해 %d, 체력 보충 %d, 종류 %s" % [f / 60.0, hurt, refills, kinds.keys()])
		check("방 %d 안내 표시" % (i + 1), go.visible and go.mode == "go", go.mode)
		while p.state != "free": await frames(1)
		Input.action_press("move_right")
		var n := 0
		while n < 60 * 12 and rooms.index == i:
			n += 1
			await frames(1)
		Input.action_release("move_right")
		while rooms.phase == "entering": await frames(1)
	check("방 3 다음은 보스방: 등장 연출 시작", rooms.index == ROOMS and rooms.phase == "intro")
	print("RESULT ", "ALL PASS" if fails == 0 else "%d FAILED" % fails)
	get_tree().quit(1 if fails else 0)
