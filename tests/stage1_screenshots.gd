extends Node
var main; var f := 0; var p; var d; var m
func _ready() -> void:
	main = load("res://tests/training_room.tscn").instantiate(); add_child(main)
func _process(_d: float) -> void:
	f += 1
	if f == 2:
		p = main.get_node("World/Player"); d = main.get_node("World/DummyFar"); m = main.get_node("World/DummyMid")
		d.attacks = false
		main.get_node("TouchControls").visible = true
		p.position = Vector2(d.position.x + 125, d.position.y); p._set_facing(-1)   # 등 뒤에서
		Input.action_press("attack")
	if p and p.state == "attack" and p.combo_step == 2 and p.attack_time > 0.13 and f < 200 and not has_meta("a"):
		set_meta("a", 1)
		get_viewport().get_texture().get_image().save_png("/tmp/st1_combo.png")
	if f == 90:
		Input.action_release("attack")
	if d and d.state == "down" and not has_meta("dn"):
		set_meta("dn", 1)
		get_viewport().get_texture().get_image().save_png("/tmp/st1_down.png")
	if p and p.state == "attack" and p.combo_step == 0 and p.attack_time > 0.08 and not has_meta("arc"):
		set_meta("arc", 1)
		get_viewport().get_texture().get_image().save_png("/tmp/st1_arc.png")
	if f > 150 and m.state == "windup" and m.state_time > 0.4 and not has_meta("w"):
		set_meta("w", 1)
		get_viewport().get_texture().get_image().save_png("/tmp/st1_windup.png")
		get_tree().quit()
	if f > 900: get_tree().quit()
