extends Node2D
## 화면 위쪽 네임드·보스 전용 체력바: 이름, %, 10% 눈금, 2단계 경계. 네임드·보스가 있을 때만 보인다.
## 빨강은 장판 전용이라 바 색은 종류마다 data/boss_data.gd의 bar를 쓴다.

const SIZE := Vector2(1080.0, 34.0)
const PANEL := Color(0.0, 0.0, 0.0, 0.62)
const FRAME := Color("C9A227")
const LAG := Color("FFF3B0")

var ratio := 0.0       # 지금 체력 비율(0~1)
var title := ""

var _target: Node2D
var _data: Dictionary
var _lag := 1.0        # 뒤따라 줄어드는 밝은 부분
var _linger := 0.0     # 쓰러진 뒤 0%를 잠깐 보여 주는 시간


func _ready() -> void:
	add_to_group("boss_bar")
	visible = false


func track(target: Node2D) -> void:
	_target = target
	_data = target.data
	title = _data.title
	ratio = 1.0
	_lag = 1.0
	_linger = 1.2


## 0보다 크면 적어도 1%로 보이게 올림한다.
func percent() -> int:
	return ceili(ratio * 100.0 - 0.0001)


func _process(delta: float) -> void:
	if is_instance_valid(_target):
		ratio = clampf(float(_target.hp) / _target.max_hp, 0.0, 1.0)
		visible = _target.state != "spawn"
	elif visible:
		_linger -= delta
		visible = ratio <= 0.0 and _linger > 0.0
	if visible:
		_lag = maxf(ratio, _lag - delta * 0.35)
		queue_redraw()


func _draw() -> void:
	var font := ThemeDB.fallback_font
	draw_rect(Rect2(-16.0, -48.0, SIZE.x + 32.0, SIZE.y + 60.0), PANEL)
	draw_string_outline(font, Vector2(0.0, -12.0), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 36, 8, Color.BLACK)
	draw_string(font, Vector2(0.0, -12.0), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 36, Color.WHITE)
	var text := "%d%%" % percent()
	draw_string_outline(font, Vector2(SIZE.x - 200.0, -10.0), text, HORIZONTAL_ALIGNMENT_RIGHT, 200.0, 36, 8, Color.BLACK)
	draw_string(font, Vector2(SIZE.x - 200.0, -10.0), text, HORIZONTAL_ALIGNMENT_RIGHT, 200.0, 36, Color("FFD60A"))
	draw_rect(Rect2(Vector2.ZERO, SIZE), Color("1B2A4A"))
	draw_rect(Rect2(0.0, 0.0, SIZE.x * _lag, SIZE.y), LAG)
	draw_rect(Rect2(0.0, 0.0, SIZE.x * ratio, SIZE.y), _data.bar)
	draw_rect(Rect2(0.0, 0.0, SIZE.x * ratio, SIZE.y * 0.35), Color(1.0, 1.0, 1.0, 0.18))
	for i in range(1, 10):
		draw_line(Vector2(SIZE.x * i / 10.0, SIZE.y * 0.55), Vector2(SIZE.x * i / 10.0, SIZE.y), Color(0, 0, 0, 0.6), 3.0)
	if _data.has("phase2_at"):
		var x: float = SIZE.x * _data.phase2_at
		draw_line(Vector2(x, -5.0), Vector2(x, SIZE.y + 5.0), FRAME, 6.0)
	draw_rect(Rect2(Vector2.ZERO, SIZE), FRAME, false, 4.0)
