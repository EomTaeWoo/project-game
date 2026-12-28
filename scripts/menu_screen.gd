extends Control
## 메뉴 화면: 타이틀 / 일시정지 / 게임오버 / 보상 화면의 버튼. 고르면 chosen(이름)을 보낸다.
## 터치는 InputEventScreenTouch를 직접 받는다(다른 손가락이 화면에 닿아 있어도 버튼이 눌리게).
## 키보드는 방향키·WASD로 고르고 Enter·Space로 누른다. 열려 있는 동안 터치와 마우스는 아래로 내려가지 않는다.

signal chosen(id: String)

const Result := preload("res://scripts/result_screen.gd")
const UiText := preload("res://scripts/ui_text.gd")
const GOLD := Color("FFC53D")
const FRAME := Color("C9A227")
const PALE := Color("B8C4D6")
const NAVY := Color("1B2A4A")
const TITLE := "MOONTIDE GARDEN"
const SUBTITLE := "BELT SCROLL ACTION"
const BUTTON := Vector2(420.0, 96.0)
const GAMEOVER_DELAY := 1.0        # 글자가 먼저 나오고 버튼이 뒤따른다

const HELP := [
	["", "KEYBOARD", "TOUCH"],
	["MOVE", "ARROWS / WASD", "DRAG LEFT SIDE"],
	["ATTACK", "Z / J", "ATK BUTTON"],
	["SKILLS", "1  2  3  4", "1 - 4 BUTTONS"],
	["AWAKEN", "R  (FULL GAUGE)", "R BUTTON"],
	["PAUSE", "ESC / P", "II BUTTON"],
]

var kind := ""                     # "" / title / pause / gameover / result
var items: Array[Dictionary] = []  # {id, text, rect}
var selected := 0
var touched := false               # 메뉴를 터치로 다뤘으면 다음 판은 터치 버튼을 처음부터 보여 준다
var stats := ""                    # 게임오버 화면의 한 줄 기록

var _t := 0.0
var _delay := 0.0
var _presses := {}                 # 터치 번호(-1 = 마우스) → 누르기 시작한 버튼


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false


func open(which: String) -> void:
	kind = which
	visible = true
	items.clear()
	selected = 0
	_t = 0.0
	_delay = 0.0
	_presses.clear()
	match kind:
		"title":
			_add("start", "START", Vector2(960.0, 640.0))
		"pause":
			_add("resume", "RESUME", Vector2(960.0, 500.0))
			_add("restart", "RESTART", Vector2(960.0, 620.0))
			_add("title", "TITLE", Vector2(960.0, 740.0))
		"gameover":
			_delay = GAMEOVER_DELAY
			_add("restart", "RESTART", Vector2(960.0, 660.0))
			_add("title", "TITLE", Vector2(960.0, 780.0))
		"result":
			_delay = Result.rows_done()
			_add("restart", "PLAY AGAIN", Vector2(735.0, 885.0))
			_add("title", "TITLE", Vector2(1185.0, 885.0))
	queue_redraw()


func close() -> void:
	kind = ""
	visible = false


## 버튼이 나타나 누를 수 있는가
func active() -> bool:
	return kind != "" and _t >= _delay


func _add(id: String, text: String, center: Vector2) -> void:
	items.append({"id": id, "text": text, "rect": Rect2(center - BUTTON * 0.5, BUTTON)})


func _process(delta: float) -> void:
	if visible:
		_t += delta / Engine.time_scale    # 보스 처치 슬로모션 중에 멈춰도 같은 속도로
		queue_redraw()


func _input(event: InputEvent) -> void:
	if kind == "":
		return
	if event is InputEventScreenTouch:
		touched = true
		_point(event.index, event.position, event.pressed)
		get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag:
		get_viewport().set_input_as_handled()
	elif event is InputEventMouse:
		get_viewport().set_input_as_handled()
		if event.device == InputEvent.DEVICE_ID_EMULATION:   # 터치에서 만들어진 마우스는 위에서 이미 처리했다
			return
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
			_point(-1, event.position, event.pressed)
		elif event is InputEventMouseMotion and _item_at(event.position) >= 0:
			selected = _item_at(event.position)
	elif active():
		if _is_any(event, ["ui_up", "ui_left", "move_up", "move_left"]):
			selected = posmod(selected - 1, items.size())
		elif _is_any(event, ["ui_down", "ui_right", "move_down", "move_right"]):
			selected = posmod(selected + 1, items.size())
		elif event.is_action_pressed("ui_accept"):
			chosen.emit(items[selected].id)
		else:
			return
		get_viewport().set_input_as_handled()


func _is_any(event: InputEvent, actions: Array[String]) -> bool:
	return actions.any(func(a: String) -> bool: return event.is_action_pressed(a))


## 같은 버튼 위에서 누르고 떼면 고른 것이다.
func _point(index: int, at: Vector2, down: bool) -> void:
	var i := _item_at(at) if active() else -1
	if down:
		_presses[index] = i
		if i >= 0:
			selected = i
		return
	var from: int = _presses.get(index, -1)
	_presses.erase(index)
	if i >= 0 and i == from:
		chosen.emit(items[i].id)


func _item_at(at: Vector2) -> int:
	for i in items.size():
		if items[i].rect.has_point(at):
			return i
	return -1


# --- 그리기 ---

func _draw() -> void:
	var fade := minf(1.0, _t / 0.3)
	match kind:
		"title":
			_draw_title()
		"pause":
			_shade(0.65)
			UiText.draw(self, "PAUSED", Vector2(0.0, 360.0), 1920.0, 110, GOLD)
		"gameover":
			_shade(0.7 * fade)
			var drop := 60.0 * pow(1.0 - fade, 2.0)
			UiText.draw(self, "GAME OVER", Vector2(0.0, 420.0 - drop), 1920.0, 170, Color(PALE, fade))
			UiText.draw(self, stats, Vector2(0.0, 520.0), 1920.0, 40, Color(1.0, 1.0, 1.0, fade))
	if active():
		for i in items.size():
			_draw_button(items[i], i == selected)


func _shade(alpha: float) -> void:
	draw_rect(Rect2(0.0, 0.0, 1920.0, 1080.0), Color(0.0, 0.0, 0.02, alpha))


func _draw_button(item: Dictionary, on: bool) -> void:
	var rect: Rect2 = item.rect
	draw_rect(rect, NAVY.lightened(0.12) if on else Color(NAVY, 0.9))
	draw_rect(rect, GOLD if on else FRAME, false, 6.0 if on else 3.0)
	UiText.draw(self, item.text, rect.position + Vector2(0.0, BUTTON.y * 0.5 + 17.0), BUTTON.x, 48, GOLD if on else Color.WHITE)


func _draw_title() -> void:
	draw_rect(Rect2(0.0, 250.0, 1920.0, 250.0), Color(0.0, 0.0, 0.02, 0.55))
	for y in [250.0, 500.0]:
		draw_line(Vector2(0.0, y), Vector2(1920.0, y), FRAME, 5.0)
	UiText.draw(self, TITLE, Vector2(0.0, 410.0), 1920.0, 150, GOLD)
	UiText.draw(self, SUBTITLE, Vector2(0.0, 470.0), 1920.0, 38, PALE)
	draw_rect(Rect2(460.0, 740.0, 1000.0, 300.0), Color(0.02, 0.03, 0.08, 0.78))
	for row in HELP.size():
		var y := 784.0 + row * 46.0
		for col in 3:
			var color := GOLD if row == 0 or col == 0 else Color.WHITE
			UiText.draw(self, HELP[row][col], Vector2([490.0, 720.0, 1100.0][col], y), -1.0, 30, color, HORIZONTAL_ALIGNMENT_LEFT)
