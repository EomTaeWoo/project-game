extends Node
## 스킬별 화면을 /tmp/st2_*.png로 저장한다. 붉은 장판 위에서 이펙트가 겹치게 세워 둔다.
var main; var p; var far; var mid; var near

func frames(n: int) -> void:
	# 기다리는 동안은 그리지 않는다(--fixed-fps 필요. GPU 파티클을 쓰게 되면 이 줄을 지운다).
	for i in n:
		RenderingServer.render_loop_enabled = i >= n - 5
		await get_tree().physics_frame

func shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("/tmp/st2_%s.png" % name)

func cast(action: String, wait: int, name: String) -> void:
	while p.state != "free": await frames(1)
	await frames(50)
	var i := 0
	for d in [far, mid, near]:
		d.attacks = false; d.state = "idle"; d.hp = 400; d.height = 0.0; d._kb_remaining = 0.0
		d.position = [Vector2(1180, 740), Vector2(1330, 790), Vector2(1020, 830)][i]
		i += 1
	p.position = Vector2(860, 780); p._set_facing(1)
	p.skills.mp = 100.0; p.skills.cooldowns[3] = 0.0; p.skills.gauge = 100.0
	Input.action_press(action); await frames(2); Input.action_release(action)
	await frames(wait)
	await shot(name)

func _ready() -> void:
	main = load("res://tests/training_room.tscn").instantiate(); add_child(main)
	await frames(2)
	p = main.get_node("World/Player")
	far = main.get_node("World/DummyFar"); mid = main.get_node("World/DummyMid"); near = main.get_node("World/DummyNear")
	main.get_node("TouchControls").visible = true
	await cast("skill_1", 50, "flame")
	await cast("skill_2", 24, "shell")
	while main.get_node("Effects").get_child_count() < 3: await frames(1)
	await frames(5); await shot("blast")
	await cast("skill_3", 16, "shock")
	await cast("skill_4", 24, "crescent")
	await cast("awakening", 40, "cutin")
	await frames(24); await shot("awaken")
	await frames(8); await shot("awaken2")
	get_tree().quit()
