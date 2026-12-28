extends Node
## 단계 4 화면을 /tmp/st4_*.png로 저장한다.
var main; var p; var rooms; var boss

func frames(n: int) -> void:
	for i in n:
		RenderingServer.render_loop_enabled = i >= n - 5
		await get_tree().physics_frame

func shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("/tmp/st4_%s.png" % name)

## 패턴을 시작해 예고 도중과 타격 순간을 찍는다.
func capture(which: String, tag: String, at: Vector2, boss_at: Vector2) -> void:
	while p.state != "free" or boss.state != "idle": await frames(5)
	p.position = at; p.invuln = 0.0; p.hp = preload("res://data/combat_data.gd").PLAYER_HP; boss.position = boss_at; boss.cooldown = 99.0
	await frames(50)
	boss.position = boss_at; boss.cooldown = 99.0
	boss.start_pattern(which)
	await frames(48); await shot(tag + "_warning")
	while boss.state == "windup": await frames(1)
	await frames(6); await shot(tag + "_hit")

func _ready() -> void:
	seed(5)
	main = load("res://scenes/main.tscn").instantiate(); add_child(main)
	p = main.get_node("World/Player"); rooms = main.get_node("Rooms")
	main.get_node("TouchControls").visible = true
	await frames(2)
	rooms.load_room(2); rooms.phase = "off"
	p.position = Vector2(1100, 780)
	boss = rooms._spawn("named", "portal", Vector2(400, 780))
	await frames(70)
	boss.hp = 700
	await capture("charge", "named_charge", Vector2(1100, 780), Vector2(1550, 780))
	boss.free()
	for z in main.get_node("Hazards").get_children(): z.free()
	rooms.load_room(3); rooms.phase = "entering"
	while rooms.phase != "intro": await frames(1)
	await frames(70); await shot("intro")
	while rooms.phase == "intro": await frames(1)
	boss = rooms._boss
	boss.hp = 2150
	await capture("slam", "slam", Vector2(1100, 800), Vector2(1500, 760))
	await capture("charge", "charge", Vector2(1000, 700), Vector2(1500, 780))
	await capture("chain", "chain", Vector2(1000, 780), Vector2(1450, 780))
	while p.state != "free": await frames(5)
	p.position = Vector2(1000, 850)
	boss.hp = 1401; boss.cooldown = 99.0
	boss.take_hit(1, 1, preload("res://data/combat_data.gd").COMBO[0], false, [])
	await frames(50); await shot("transition")
	while boss.state != "idle": await frames(1)
	boss.cooldown = 99.0
	await capture("flood", "flood", Vector2(1000, 850), Vector2(1400, 760))
	await capture("chain", "chain2", Vector2(1000, 780), Vector2(1450, 780))
	while p.state != "free": await frames(5)
	p.position = Vector2(1100, 800); boss.position = Vector2(1400, 780)
	boss.hp = 1; boss.invuln = 0.0
	boss.take_hit(5, 1, preload("res://data/combat_data.gd").COMBO[2], true, [])
	await frames(60); await shot("finish")
	while rooms.phase == "finish": await frames(1)
	await frames(8); await shot("blast")
	await frames(70); await shot("clear")
	while rooms.phase != "reward": await frames(1)
	await frames(130); await shot("reward")
	get_tree().quit()
