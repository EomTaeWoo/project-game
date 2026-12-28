extends Node
## 단계 6 화면을 /tmp/st6_*.png로 저장하고, 캐릭터 실루엣이 서로 얼마나 다른지와 최대 상황의 그리기 횟수를 잰다.
## 실루엣: 7종을 검게 칠해 같은 자세로 세운 뒤, 발바닥 가운데를 맞춰 겹친 비율(교집합/합집합)이 0.7 미만이어야 한다.
var main; var p; var rooms
var fails := 0

func frames(n: int) -> void:
	for i in n:
		RenderingServer.render_loop_enabled = i >= n - 5   # --fixed-fps가 있어야 한다. GPU 파티클을 쓰게 되면 지운다
		await get_tree().physics_frame

func shot(name: String) -> Image:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png("/tmp/st6_%s.png" % name)
	return img

func put(kind: String, pos: Vector2) -> Node2D:
	var m = rooms._spawn(kind, "portal", Vector2.ZERO)
	m.position = pos; m.cooldown = 99.0; m._to_idle(); m.invuln = 0.0
	return m

func clear() -> void:
	for m in get_tree().get_nodes_in_group("monsters"): m.free()

func silhouettes() -> void:
	var black := ShaderMaterial.new()
	black.shader = Shader.new()
	black.shader.code = "shader_type canvas_item;\nvoid fragment() { COLOR = vec4(0.0, 0.0, 0.0, step(0.5, COLOR.a)); }"
	var back := ColorRect.new()
	back.size = Vector2(1920, 1080); back.color = Color.WHITE
	var layer := CanvasLayer.new(); layer.layer = 50; layer.add_child(back); add_child(layer)
	const Mart := preload("res://scripts/monster_art.gd")
	const Bart := preload("res://scripts/boss_art.gd")
	var names := ["player", "melee", "ranged", "heavy", "named", "boss"]
	var xs := [160.0, 430.0, 680.0, 960.0, 1290.0, 1660.0]
	p.reparent(layer); p.position = Vector2(xs[0], 800); p.set_physics_process(false); p.get_node("Shadow").hide(); p.body.material = black
	p.body.modulate = Color.WHITE   # 무적 깜빡임으로 옅어져 있을 수 있다
	for i in range(1, 6):
		var m = put(names[i], Vector2(xs[i], 800))
		m.reparent(layer); m.set_physics_process(false); m.shadow.hide(); m.position = Vector2(xs[i], 800); m.facing = 1; m.material = black
		m.queue_redraw()
	main.visible = false
	for c in main.get_children(): if c is CanvasLayer: c.visible = false
	await frames(6)
	var img: Image = await shot("silhouettes")
	var masks := []
	for x in xs:
		var set_ := {}
		for dx in range(-150, 190, 3):
			for y in range(330, 830, 3):
				if img.get_pixel(clampi(int(x) + dx, 0, 1919), y).v < 0.5: set_[Vector2i(dx, y)] = true
		masks.append(set_)
		if set_.size() < 500:
			fails += 1; print("FAIL 실루엣이 그려지지 않음 x=%.0f" % x)
	for i in 6:
		for j in range(i + 1, 6):
			var both := 0
			for k in masks[i]: if masks[j].has(k): both += 1
			var iou: float = float(both) / (masks[i].size() + masks[j].size() - both)
			var ok: bool = iou < 0.7
			if not ok: fails += 1
			print("PASS " if ok else "FAIL ", "실루엣 %s / %s 겹침 %.2f" % [names[i], names[j], iou])

func _ready() -> void:
	seed(6)
	main = load("res://scenes/main.tscn").instantiate(); add_child(main)
	p = main.get_node("World/Player"); rooms = main.get_node("Rooms")
	main.get_node("DebugLayer/DebugLabel").visible = false
	main.get_node("TouchControls").visible = false
	await frames(2)
	rooms.load_room(1); rooms.phase = "off"
	p.position = Vector2(700, 760)
	put("melee", Vector2(980, 700)); put("ranged", Vector2(1420, 690)); put("heavy", Vector2(1250, 880))
	var foe = put("melee", Vector2(820, 760))
	await frames(40)
	RenderingServer.render_loop_enabled = true
	await RenderingServer.frame_post_draw
	print("보통 상황(몬스터 4마리) 그리기 횟수 ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
	for skill in 5:
		while p.state != "free": await frames(1)
		p.position = Vector2(700, 760); p.invuln = 5.0; p.skills.mp = 100.0; p.skills.gauge = 100.0
		p._set_facing(1)
		p.skills._wanted = skill; p.skills._buffer = 0.2
		if skill == 1:   # 폭발탄은 터지는 순간을 찍는다
			while Sound.counts.get("explosion", 0) == 0: await frames(1)
			await frames(6)
		else:
			await frames([45, 0, 19, 21, 50][skill])
		await shot("skill_%d" % (skill + 1))
		if skill == 4:
			await frames(18); await shot("skill_5_blast")
		await frames(90)
	clear()
	await frames(80)
	# 최대 상황: 몬스터 10마리 + 각성기 폭발 3개 + 폭발탄 + 충격파 + 장판
	for i in 10: put(["melee", "ranged", "heavy"][i % 3], Vector2(350 + i * 130, 640 + (i * 97) % 320))
	var z = preload("res://scripts/hazard_zone.gd").new(); z.radius = Vector2(300, 108); z.position = Vector2(960, 800); z.progress = 0.5
	main.get_node("Hazards").add_child(z)
	await frames(4)
	p.skills._awakening_blast(p.skills.Data.SKILLS[4])
	preload("res://scripts/fx.gd").explosion(get_tree(), Vector2(960, 720), 280.0, 45)
	preload("res://scripts/fx.gd").shock(get_tree(), Vector2(700, 760), Vector2(330, 140))
	await frames(7)
	await shot("max")
	var calls := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
	print("최대 상황 그리기 횟수 ", calls, ", 파티클 ", preload("res://scripts/fx.gd").live_particles(get_tree()))
	clear(); z.free()
	await silhouettes()
	print("RESULT ", "ALL PASS" if fails == 0 else "%d FAILED" % fails)
	get_tree().quit(1 if fails else 0)
