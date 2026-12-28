extends "res://tests/bot.gd"
## 봇의 판단은 그대로 두고, 실제 화면 터치 이벤트로만 조작한다(0번 손가락 = 패드, 1번부터 = 버튼).
const PAD := Vector2(300, 820)

var want := {}
var held := {}        # 액션 → 손가락 번호
var pad_down := false


func touch(index: int, pos: Vector2, down: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = index; e.position = main.get_viewport().get_final_transform() * pos; e.pressed = down
	Input.parse_input_event(e)


func drag(pos: Vector2) -> void:
	var e := InputEventScreenDrag.new()
	e.index = 0; e.position = main.get_viewport().get_final_transform() * pos
	Input.parse_input_event(e)


func press(action: String) -> void:
	want[action] = true


func release() -> void:
	want.clear()


## 이번 프레임에 원하는 입력과 지금 손가락 상태의 차이만 터치로 보낸다.
func flush() -> void:
	var dir := Vector2(float(want.has("move_right")) - float(want.has("move_left")),
		float(want.has("move_down")) - float(want.has("move_up")))
	if (dir != Vector2.ZERO) != pad_down:
		pad_down = not pad_down
		touch(0, PAD, pad_down)
	if pad_down: drag(PAD + dir.normalized() * 130.0)
	var tc = main.get_node("TouchControls")
	for i in ACTIONS.size():
		var a: String = ACTIONS[i]
		if want.has(a) != held.has(a):
			touch(i + 1, tc._buttons[a].position, want.has(a))
			if want.has(a): held[a] = true
			else: held.erase(a)
