extends CanvasLayer
## 터치 가상 패드. 화면 왼쪽 절반 아무 곳이나 눌러 끌면 그 자리에서 패드가 생기고,
## 이동 액션 4개를 기울인 만큼의 강도로 눌러 준다(Input.get_axis가 아날로그로 읽음).
## 터치 화면이 있는 기기에서만 보이고, 키보드 조작과 함께 쓸 수 있다.

const RADIUS := 130.0       # 패드 반경(뷰포트 픽셀, 1920x1080 기준)
const DEADZONE := 0.2
const HOME := Vector2(300.0, 820.0)   # 손을 뗐을 때 패드가 쉬는 자리

var _touch_index := -1
var _origin := HOME
var _vector := Vector2.ZERO

@onready var pad: Node2D = $Pad
@onready var debug_button: Button = $DebugButton


func _ready() -> void:
	visible = DisplayServer.is_touchscreen_available()
	debug_button.pressed.connect(_on_debug_pressed)
	_update_pad()


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		visible = true
		if event.pressed and _touch_index == -1 and _in_pad_zone(event.position):
			_touch_index = event.index
			_origin = event.position
			_apply(Vector2.ZERO)
			get_viewport().set_input_as_handled()
		elif not event.pressed and event.index == _touch_index:
			_release()
			get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag and event.index == _touch_index:
		var v: Vector2 = (event.position - _origin) / RADIUS
		_apply(v.limit_length(1.0))
		get_viewport().set_input_as_handled()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		_release()


func _in_pad_zone(pos: Vector2) -> bool:
	var size := get_viewport().get_visible_rect().size
	return pos.x < size.x * 0.5 and pos.y > size.y * 0.25


func _release() -> void:
	_touch_index = -1
	_origin = HOME
	_apply(Vector2.ZERO)


func _apply(v: Vector2) -> void:
	_vector = v
	_set_action("move_left", -v.x)
	_set_action("move_right", v.x)
	_set_action("move_up", -v.y)
	_set_action("move_down", v.y)
	_update_pad()


func _set_action(action: String, strength: float) -> void:
	if strength > DEADZONE:
		Input.action_press(action, clampf(strength, 0.0, 1.0))
	else:
		Input.action_release(action)


func _update_pad() -> void:
	pad.position = _origin
	pad.set("knob", _vector * RADIUS)
	pad.set("active", _touch_index != -1)
	pad.queue_redraw()


## 키보드가 없는 기기용 F3 대체 버튼.
func _on_debug_pressed() -> void:
	var event := InputEventAction.new()
	event.action = "toggle_debug"
	event.pressed = true
	Input.parse_input_event(event)
