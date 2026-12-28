extends Node
var main
var f := 0
var log := []
func _ready() -> void:
	main = load("res://tests/training_room.tscn").instantiate()
	add_child(main)
func press(a: String, on: bool) -> void:
	if on: Input.action_press(a)
	else: Input.action_release(a)
func _physics_process(_d: float) -> void:
	f += 1
	var p: Node2D = main.get_node("World/Player")
	var cam: Camera2D = main.get_node("Camera2D")
	var lab: Label = main.get_node("DebugLayer/DebugLabel")
	match f:
		2:
			print("START player=", p.position, " actions=", InputMap.has_action("move_left"), " ysort=", main.get_node("World").y_sort_enabled)
			press("move_right", true)
		400:
			press("move_right", false)
			print("RIGHT player=", p.position, " facing=", p.facing, " body_scale=", p.get_node("Body").scale.x, " cam=", cam.get_screen_center_position())
			press("move_up", true)
		520:
			press("move_up", false)
			print("UP player=", p.position)
			press("move_left", true)
		1000:
			press("move_left", false)
			print("LEFT player=", p.position, " facing=", p.facing, " body_scale=", p.get_node("Body").scale.x, " cam=", cam.get_screen_center_position())
			press("move_down", true)
		1150:
			press("move_down", false)
			print("DOWN player=", p.position)
			press("move_right", true); press("move_up", true)
		1170:
			press("move_right", false); press("move_up", false)
			print("DIAG player=", p.position)
			var ev := InputEventKey.new(); ev.physical_keycode = KEY_F3; ev.pressed = true
			Input.parse_input_event(ev)
		1172:
			print("DEBUG visible after F3=", lab.visible, " text=", lab.text.replace("\n"," | "))
			var ev2 := InputEventKey.new(); ev2.physical_keycode = KEY_F3; ev2.pressed = false
			Input.parse_input_event(ev2)
		1180:
			# Y-sort check: put player just above (behind) DummyFar and just below (in front)
			var d: Node2D = main.get_node("World/DummyFar")
			p.position = Vector2(d.position.x, d.position.y - 20)
		1182:
			var d: Node2D = main.get_node("World/DummyFar")
			print("YSORT behind: player.y=", p.position.y, " dummy.y=", d.position.y, " player_drawn_before_dummy=", p.position.y < d.position.y)
			print("SHADOW z abs=", p.get_node("Shadow").z_index, " bg z=", main.get_node("Background").z_index)
			get_tree().quit()
