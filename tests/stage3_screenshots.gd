extends Node
## 단계 3 화면을 /tmp/st3_*.png로 저장한다.
var main; var p; var rooms

func frames(n: int) -> void:
	for i in n:
		RenderingServer.render_loop_enabled = i >= n - 5
		await get_tree().physics_frame

func shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("/tmp/st3_%s.png" % name)

func put(kind: String, pos: Vector2, state: String) -> Node2D:
	rooms._spawn(kind, "portal", Vector2.ZERO)
	var m = get_tree().get_nodes_in_group("monsters").back()
	m.position = pos; m.cooldown = 99.0
	if state != "spawn": m._to_idle()
	return m

func clear() -> void:
	for m in get_tree().get_nodes_in_group("monsters"): m.free()

func _ready() -> void:
	seed(3)
	main = load("res://scenes/main.tscn").instantiate(); add_child(main)
	p = main.get_node("World/Player"); rooms = main.get_node("Rooms")
	main.get_node("TouchControls").visible = true
	await frames(2)
	rooms.load_room(1); rooms.phase = "off"
	p.position = Vector2(700, 780)
	put("melee", Vector2(820, 780), "idle").cooldown = 0.0
	put("ranged", Vector2(1250, 720), "idle").cooldown = 0.0
	put("melee", Vector2(1100, 900), "spawn")
	put("heavy", Vector2(1400, 860), "spawn")
	await frames(26); await shot("mix")
	await frames(28); await shot("hit")
	clear()
	await frames(60)
	p.position = Vector2(800, 780); p.invuln = 0.0
	put("heavy", Vector2(1010, 780), "idle").cooldown = 0.0
	put("melee", Vector2(560, 860), "idle")
	await frames(50); await shot("slam_warning")
	p.skills.mp = 100.0
	await frames(18); await shot("slam_hit")
	await frames(22); await shot("down")
	clear()
	await frames(100)
	rooms.wave = 99; rooms.phase = "fight"
	await frames(20); await shot("go")
	rooms.load_room(2); rooms.wave = 99; rooms.phase = "fight"
	p.position.x = 2900.0
	await frames(120); await shot("boss_gate")
	get_tree().quit()
