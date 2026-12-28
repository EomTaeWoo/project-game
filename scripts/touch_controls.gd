extends CanvasLayer
## 터치 가상 패드. 화면 왼쪽 절반 아무 곳이나 눌러 끌면 그 자리에서 패드가 생기고,
## 이동 액션 4개를 기울인 만큼의 강도로 눌러 준다(Input.get_axis가 아날로그로 읽음).
## 화면 오른쪽 버튼(기본공격, 스킬 1~4, 각성기)은 누르고 있는 동안 해당 액션을 누른다.
## 패드와 버튼은 터치 번호(index)를 따로 기억해 여러 손가락으로 동시에 쓸 수 있다.
## 터치 화면이 있는 기기에서만 보이고, 키보드 조작과 함께 쓸 수 있다.

signal pause_pressed
signal mute_pressed

const RADIUS := 130.0       # 패드 반경(뷰포트 픽셀, 1920x1080 기준)
const DEADZONE := 0.2
const HOME := Vector2(300.0, 820.0)   # 손을 뗐을 때 패드가 쉬는 자리
const ATTACK_CENTER := Vector2(1680.0, 850.0)
const ATTACK_RADIUS := 115.0
const SKILL_RADIUS := 72.0
const SKILL_CENTERS: Array[Vector2] = [Vector2(1444, 892), Vector2(1470, 734), Vector2(1590, 627),
	Vector2(1750, 620), Vector2(1820, 455)]   # 1·2·3·4, 각성기
const PAUSE_CENTER := Vector2(1650.0, 64.0)
const PAUSE_RADIUS := 44.0
const MUTE_CENTER := Vector2(1540.0, 64.0)
const TOUCH_SLOP := 1.25    # 그림보다 조금 넓게 눌러도 인식

const Data := preload("res://data/skill_data.gd")
const TouchButton := preload("res://scripts/touch_button.gd")

var _touch_index := -1
var _origin := HOME
var _vector := Vector2.ZERO
var _buttons := {}          # 액션 이름 → 버튼
var _held := {}             # 터치 번호 → 누르고 있는 액션

@onready var pad: Node2D = $Pad
@onready var debug_button: Button = $DebugButton
@onready var attack_button: Node2D = $AttackButton


func _ready() -> void:
	visible = DisplayServer.is_touchscreen_available()
	debug_button.pressed.connect(_on_debug_pressed)
	attack_button.position = ATTACK_CENTER
	attack_button.radius = ATTACK_RADIUS
	_buttons["attack"] = attack_button
	for i in Data.SKILLS.size():
		var b := TouchButton.new()
		b.position = SKILL_CENTERS[i]
		b.radius = SKILL_RADIUS
		b.label = Data.SKILLS[i].key
		b.caption = Data.SKILLS[i].name
		b.skill = i
		add_child(b)
		_buttons[Data.SKILLS[i].action] = b
	var pause := TouchButton.new()
	pause.position = PAUSE_CENTER
	pause.radius = PAUSE_RADIUS
	pause.label = "II"
	add_child(pause)
	var mute := TouchButton.new()
	mute.position = MUTE_CENTER
	mute.radius = PAUSE_RADIUS
	mute.speaker = true
	add_child(mute)
	_update_pad()


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		visible = true
		if event.pressed and event.position.distance_to(PAUSE_CENTER) <= PAUSE_RADIUS * TOUCH_SLOP:
			get_viewport().set_input_as_handled()
			pause_pressed.emit()
			return
		if event.pressed and event.position.distance_to(MUTE_CENTER) <= PAUSE_RADIUS * TOUCH_SLOP:
			get_viewport().set_input_as_handled()
			mute_pressed.emit()
			return
		var action := _button_at(event.position) if event.pressed else ""
		if action != "":
			_held[event.index] = action
			_set_button(action, true)
			get_viewport().set_input_as_handled()
		elif not event.pressed and _held.has(event.index):
			_release_button(event.index)
			get_viewport().set_input_as_handled()
		elif event.pressed and _touch_index == -1 and _in_pad_zone(event.position):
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
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_WINDOW_FOCUS_OUT, NOTIFICATION_PAUSED] \
			and is_node_ready():
		release_all()


func _exit_tree() -> void:
	release_all()


## 누르고 있던 패드와 버튼을 모두 놓는다. 멈추거나 판이 끝난 동안 손을 떼면 그 입력을 받지 못하기 때문이다.
func release_all() -> void:
	if _touch_index != -1:
		_release()
	for index in _held.keys():
		_release_button(index)


## 누른 자리에서 가장 가까운(아직 안 눌린) 버튼의 액션. 없으면 빈 문자열.
func _button_at(pos: Vector2) -> String:
	var found := ""
	var best := TOUCH_SLOP
	for action: String in _buttons:
		var d: float = pos.distance_to(_buttons[action].position) / _buttons[action].radius
		if d <= best and not _held.values().has(action):
			best = d
			found = action
	return found


func _set_button(action: String, down: bool) -> void:
	if down:
		Input.action_press(action)
	else:
		Input.action_release(action)
	_buttons[action].pressed = down
	_buttons[action].queue_redraw()


func _release_button(index: int) -> void:
	_set_button(_held[index], false)
	_held.erase(index)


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
