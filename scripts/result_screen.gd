extends Control
## 던전 클리어 연출: 임무 완료 → 보상 획득 화면(임시 목록). mode: "" / "clear" / "reward"
## 보상 화면에는 소요 시간과 최대 콤보도 보여 준다. 다시 하기 / 타이틀 버튼은 menu_screen.gd가 그린다.

const Data := preload("res://data/boss_data.gd")
const Difficulty := preload("res://data/difficulty_data.gd")
const UiText := preload("res://scripts/ui_text.gd")
const GOLD := Color("FFC53D")
const FRAME := Color("C9A227")
const DARK := Color("14121c")
const ROW_DELAY := 0.35      # 보상이 하나씩 나타나는 간격

var elapsed := 0.0
var best_combo := 0

var mode := "":
	set(value):
		mode = value
		visible = mode != ""
		_t = 0.0
var _t := 0.0


## 보상이 다 나오는 시각. 이때부터 메뉴 버튼이 뜬다.
static func rows_done() -> float:
	return 0.6 + Data.REWARDS.size() * ROW_DELAY


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false


func _process(delta: float) -> void:
	if visible:
		_t += delta
		queue_redraw()


func _draw() -> void:
	if mode == "clear":
		_draw_clear()
	elif mode == "reward":
		_draw_reward()


func _draw_clear() -> void:
	var fade := minf(1.0, _t / 0.25)
	draw_rect(Rect2(0.0, 380.0, 1920.0, 260.0), Color(0.0, 0.0, 0.02, 0.6 * fade))
	for y in [380.0, 640.0]:
		var half := 960.0 * (1.0 - pow(1.0 - minf(1.0, _t / 0.5), 3.0))
		draw_line(Vector2(960.0 - half, y), Vector2(960.0 + half, y), FRAME, 6.0)
	var zoom := 1.0 + 1.2 * pow(1.0 - minf(1.0, _t / 0.3), 2.0)
	draw_set_transform(Vector2(960.0, 510.0), 0.0, Vector2.ONE * zoom)
	_text("임무 완료", Vector2(-900.0, 62.0), 1800.0, 192, Color(GOLD, fade))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_reward() -> void:
	var open := 1.0 - pow(1.0 - minf(1.0, _t / 0.3), 3.0)
	draw_rect(Rect2(Vector2.ZERO, Vector2(1920.0, 1080.0)), Color(0.0, 0.0, 0.02, 0.6 * open))
	var panel := Rect2(500.0, 540.0 - 450.0 * open, 920.0, 900.0 * open)
	draw_rect(panel, Color(0.04, 0.05, 0.1, 0.92))
	draw_rect(panel, FRAME, false, 6.0)
	if open < 1.0:
		return
	_text("획득 보상", Vector2(560.0, 185.0), 800.0, 72, GOLD)
	draw_line(Vector2(620.0, 215.0), Vector2(1300.0, 215.0), FRAME, 3.0)
	_draw_stat("걸린 시간 (%s)" % Difficulty.level().name, UiText.clock(elapsed), 275.0)
	_draw_stat("최대 콤보", str(best_combo), 335.0)
	for i in Data.REWARDS.size():
		var k := clampf((_t - 0.4 - i * ROW_DELAY) / 0.2, 0.0, 1.0)
		if k > 0.0:
			_draw_row(Data.REWARDS[i], 375.0 + i * 130.0, k)


func _draw_stat(label: String, value: String, y: float) -> void:
	UiText.draw(self, label, Vector2(640.0, y), 640.0, 44, Color("B8C4D6"), HORIZONTAL_ALIGNMENT_LEFT)
	UiText.draw(self, value, Vector2(640.0, y), 640.0, 44, Color.WHITE, HORIZONTAL_ALIGNMENT_RIGHT)


func _draw_row(item: Dictionary, y: float, k: float) -> void:
	var x := 620.0 + 60.0 * (1.0 - k)
	draw_rect(Rect2(x, y, 680.0, 110.0), Color(0.11, 0.16, 0.29, 0.8 * k))
	draw_rect(Rect2(x, y, 680.0, 110.0), Color(FRAME, 0.6 * k), false, 3.0)
	var c := Vector2(x + 60.0, y + 55.0)
	draw_colored_polygon(PackedVector2Array([c + Vector2(0, -38), c + Vector2(28, 0), c + Vector2(0, 38), c + Vector2(-28, 0)]),
		Color(item.color, k))
	draw_colored_polygon(PackedVector2Array([c + Vector2(0, -38), c + Vector2(28, 0), c + Vector2(0, -6)]),
		Color(1.0, 1.0, 1.0, 0.45 * k))
	var font := ThemeDB.fallback_font
	draw_string(font, Vector2(x + 120.0, y + 70.0), item.name, HORIZONTAL_ALIGNMENT_LEFT, -1, 48, Color(1.0, 1.0, 1.0, k))
	draw_string(font, Vector2(x + 440.0, y + 70.0), item.amount, HORIZONTAL_ALIGNMENT_RIGHT, 215.0, 48, Color(GOLD, k))


func _text(text: String, at: Vector2, w: float, font_size: int, color: Color) -> void:
	var font := ThemeDB.fallback_font
	draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_CENTER, w, font_size, 20, Color(DARK, color.a))
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_CENTER, w, font_size, color)
