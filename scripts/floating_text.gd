extends Node2D
## 떠오르며 사라지는 글자(데미지 숫자, 판정 문구). 검은 외곽선 필수(그래픽 가이드 7절).

var text := ""
var color := Color.WHITE
var font_size := 48
var life := 0.7
var rise := 60.0
var pop := false

var _t := 0.0
var _start := Vector2.ZERO


func _ready() -> void:
	_start = position


func _process(delta: float) -> void:
	_t += delta
	if _t >= life:
		queue_free()
		return
	var k := _t / life
	position = _start + Vector2(0.0, -rise * (1.0 - pow(1.0 - k, 2.0)))
	modulate.a = 1.0 if k < 0.6 else 1.0 - (k - 0.6) / 0.4
	scale = Vector2.ONE * (1.0 + 0.35 * maxf(0.0, 1.0 - _t / 0.12)) if pop else Vector2.ONE
	queue_redraw()


func _draw() -> void:
	var font := ThemeDB.fallback_font
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var p := Vector2(-w * 0.5, 0.0)
	draw_string_outline(font, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 10, Color.BLACK)
	draw_string(font, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
