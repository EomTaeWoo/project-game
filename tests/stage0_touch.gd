extends Node
var main
var f := 0
func _ready() -> void:
	main = load("res://tests/training_room.tscn").instantiate()
	add_child(main)
func w(v: Vector2) -> Vector2:
	return get_viewport().get_final_transform() * v
func touch(idx: int, pos: Vector2, pressed: bool) -> void:
	var e := InputEventScreenTouch.new(); e.index = idx; e.position = w(pos); e.pressed = pressed
	Input.parse_input_event(e)
func drag(idx: int, pos: Vector2) -> void:
	var e := InputEventScreenDrag.new(); e.index = idx; e.position = w(pos)
	Input.parse_input_event(e)
func _physics_process(_d: float) -> void:
	f += 1
	var p: Node2D = main.get_node("World/Player")
	var lab: Label = main.get_node("DebugLayer/DebugLabel")
	var tc = main.get_node("TouchControls")
	match f:
		2:
			print("START ", p.position, " touch_visible=", tc.visible)
			touch(0, Vector2(400, 800), true)
		4:
			drag(0, Vector2(530, 800))   # 오른쪽 끝까지
		64:
			print("AFTER right drag 1s: ", p.position, " strength=", Input.get_action_strength("move_right"), " visible=", tc.visible)
			drag(0, Vector2(400, 670))    # 위로
		124:
			print("AFTER up drag 1s: ", p.position)
			drag(0, Vector2(440, 800))    # 데드존 안쪽 살짝(0.3) → 느리게
		184:
			print("AFTER weak right 1s: ", p.position)
			touch(0, Vector2(440, 800), false)
		186:
			var x := p.position.x
			print("RELEASED actions: ", Input.is_action_pressed("move_right"), Input.is_action_pressed("move_up"))
		220:
			print("STILL after release: ", p.position)
			touch(1, Vector2(1500, 800), true)   # 오른쪽 절반은 패드 아님
			drag(1, Vector2(1700, 800))
		260:
			print("RIGHT-HALF touch ignored: ", p.position, " right_pressed=", Input.is_action_pressed("move_right"))
			touch(1, Vector2(1700, 800), false)
			main.get_node("TouchControls")._on_debug_pressed()
		262:
			print("DEBUG btn toggled visible=", lab.visible)
			get_tree().quit()
