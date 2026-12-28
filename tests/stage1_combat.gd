extends Node
var main
var f := 0
var p
var far; var mid; var near
var combo
var log := {}
var hits_seen := []
func _ready() -> void:
	seed(7)
	main = load("res://tests/training_room.tscn").instantiate()
	add_child(main)
func numbers() -> Array:
	var out := []
	for n in main.get_node("DamageNumbers").get_children(): out.append(n.text)
	return out
func _physics_process(_d: float) -> void:
	f += 1
	if f == 1:
		p = main.get_node("World/Player"); far = main.get_node("World/DummyFar"); mid = main.get_node("World/DummyMid"); near = main.get_node("World/DummyNear")
		combo = main.get_node("HUD/ComboCounter")
		far.attacks = false
	# 1) 같은 라인: DummyFar(1000,650) 왼쪽 120px에 붙어서 3연타(누르고 있기)
	if f == 2:
		p.position = Vector2(880, 650); p._set_facing(1)
		Input.action_press("attack")
	if f > 2 and f < 80:
		for t in numbers():
			if not hits_seen.has(t): pass
		if far.state == "knockdown" and not log.has("kd"):
			log["kd"] = f
			print("KNOCKDOWN at frame ", f, " hp=", far.hp, "/", far.max_hp, " step=", p.combo_step)
	if f == 40:
		Input.action_release("attack")
	if f == 60:
		print("COMBO after 3 hits: count=", combo.count, " visible=", combo.visible, " far.state=", far.state, " far.x=", far.position.x)
	if f > 60 and f < 200 and far.state == "idle" and not log.has("up"):
		log["up"] = f
		print("GOT UP (idle) at frame ", f, " (", (f - log.kd) / 60.0, "s after knockdown)")
	if f == 150:
		print("COMBO at 1.5s: ", combo.count)
	if f == 200:
		print("COMBO at ~2.3s: ", combo.count, " visible=", combo.visible)
	# 2) 깊이 어긋남: y 차이 60 → 안 맞음
	if f == 210:
		log["hp_before"] = far.hp
		p.position = Vector2(far.position.x - 120, far.position.y + 60); p._set_facing(1)
		Input.action_press("attack")
	if f == 250:
		Input.action_release("attack")
	if f == 290:
		print("DEPTH OFF by 60: far.hp ", log.hp_before, " -> ", far.hp, " (should equal)")
	# 경계: 차이 30 → 맞음
	if f == 300:
		log["hp_before2"] = far.hp
		p.position = Vector2(far.position.x - 120, far.position.y + 30); p._set_facing(1)
		Input.action_press("attack")
	if f == 304:
		Input.action_release("attack")
	if f == 330:
		print("DEPTH OFF by 30: far.hp ", log.hp_before2, " -> ", far.hp, " (should drop)")
	# 3) Back Attack: 더미(바라봄 -1, 왼쪽) 오른쪽 뒤에서 왼쪽을 보고 때림
	if f == 400:
		p.position = Vector2(far.position.x + 120, far.position.y); p._set_facing(-1)
		Input.action_press("attack")
	if f == 403:
		Input.action_release("attack")
	if f == 412:
		print("BACK: callouts=", numbers().filter(func(t): return t == "Back Attack" or t == "Counter"))
	# 4) Counter: DummyMid가 windup일 때 앞에서 때림
	if f > 450 and f < 900 and mid.state == "windup" and not log.has("ctr"):
		log["ctr"] = f
		p.position = Vector2(mid.position.x - 130, mid.position.y); p._set_facing(1)
		Input.action_press("attack")
	if log.has("ctr") and f == log.ctr + 3:
		Input.action_release("attack")
	if log.has("ctr") and f == log.ctr + 12:
		print("COUNTER: mid.state=", mid.state, " callouts=", numbers().filter(func(t): return t == "Back Attack" or t == "Counter"))
	# 5) 터치 공격 버튼
	if f == 950:
		p.position = Vector2(near.position.x - 130, near.position.y); p._set_facing(1)
		log["near_hp"] = near.hp
		var e := InputEventScreenTouch.new(); e.index = 1; e.position = get_viewport().get_final_transform() * Vector2(1680, 850); e.pressed = true
		Input.parse_input_event(e)
	if f == 960:
		print("TOUCH ATK pressed: attack_pressed=", Input.is_action_pressed("attack"), " player.state=", p.state)
		var e := InputEventScreenTouch.new(); e.index = 1; e.position = get_viewport().get_final_transform() * Vector2(1680, 850); e.pressed = false
		Input.parse_input_event(e)
	if f == 1000:
		print("TOUCH ATK: near.hp ", log.near_hp, " -> ", near.hp, " attack_pressed=", Input.is_action_pressed("attack"))
		get_tree().quit()
