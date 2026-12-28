extends Node
## 단계 5 화면을 /tmp/st5_*.png로 저장한다.
var game

func frames(n: int) -> void:
	for i in n:
		RenderingServer.render_loop_enabled = i >= n - 5
		await get_tree().physics_frame

func shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("/tmp/st5_%s.png" % name)

func _ready() -> void:
	seed(5)
	game = load("res://scenes/game.tscn").instantiate(); add_child(game)
	await frames(90); await shot("title")
	game.start_run()
	var m = game.run
	await frames(130)
	var s = m.player.skills
	m.touch.visible = false
	m.player.hp = 1540; s.mp = 46.0; s.gauge = 100.0
	s.cooldowns.assign([3.4, 0.0, 6.9, 0.5, 0.0])
	for i in 12: m.combo.register_hit()
	await frames(6); await shot("hud_keyboard")
	m.touch.visible = true
	s.gauge = 62.0
	await frames(6); await shot("hud_touch")
	game.pause()
	await frames(30); await shot("pause")
	game.resume()
	m.player.invuln = 0.0; m.player.state = "free"; m.player.hp = 1
	m.player.take_hit(-1, preload("res://data/monster_data.gd").KINDS.melee.attack)
	while game.menu.kind == "": await frames(1)
	await frames(90); await shot("gameover")
	game.start_run()
	m = game.run
	m.rooms.load_room(3); m.rooms.phase = "entering"
	while m.rooms.phase != "fight": await frames(1)
	m.touch.visible = false; m.rooms.elapsed = 272.0; m.combo.best = 41
	m.rooms._boss.phase = 1; m.rooms._boss.hp = 1
	await frames(10); await shot("boss")
	m.rooms._boss.take_hit(5, 1, preload("res://data/combat_data.gd").COMBO[2], false, [])
	while game.menu.kind == "": await frames(1)
	await frames(150); await shot("result")
	get_tree().quit()
