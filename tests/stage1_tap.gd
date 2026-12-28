extends Node
var main; var f := 0; var p; var d
func _ready() -> void:
	main = load("res://tests/training_room.tscn").instantiate(); add_child(main)
func _physics_process(_d: float) -> void:
	f += 1
	if f == 1:
		p = main.get_node("World/Player"); d = main.get_node("World/DummyNear"); d.attacks = false
		p.position = Vector2(d.position.x - 120, d.position.y); p._set_facing(1)
	if f == 5: Input.action_press("attack")
	if f == 6: Input.action_release("attack")
	if f > 5 and f < 60 and p.state == "attack": print("f", f, " step=", p.combo_step, " t=", snappedf(p.attack_time, 0.001), " hp=", d.hp)
	if f == 60:
		print("ONE TAP total hp lost: ", d.max_hp - d.hp)
		get_tree().quit()
