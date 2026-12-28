extends Control
## 보스 컷인(오리지널): 화면 위쪽 띠에 보스 모습과 이름. 등장과 2단계 전환에 쓴다.
## 싸우는 바닥(벨트)을 가리지 않게 위쪽에만 그린다.

const Art := preload("res://scripts/boss_art.gd")
const Rig := preload("res://scripts/rig.gd")
const Data := preload("res://data/boss_data.gd")

const TOP := 130.0
const HEIGHT := 400.0
const SLANT := 60.0

var kind := "boss"
var caption := ""
var awake := false
var duration := 2.0
var _t := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	position = Vector2(0.0, TOP)
	size = Vector2(1920.0, HEIGHT)
	clip_contents = true
	modulate.a = 0.0


func _physics_process(delta: float) -> void:
	_t += delta
	if _t >= duration:
		queue_free()
		return
	modulate.a = minf(1.0, _t / 0.15) * minf(1.0, (duration - _t) / 0.25)
	queue_redraw()


func _draw() -> void:
	var data: Dictionary = Data.KINDS[kind]
	var slide := 1.0 - pow(1.0 - clampf(_t / 0.4, 0.0, 1.0), 3.0)
	var w := size.x
	draw_colored_polygon(PackedVector2Array([Vector2(0, 0), Vector2(w, SLANT), Vector2(w, HEIGHT),
		Vector2(0, HEIGHT - SLANT)]), Color(0.043, 0.063, 0.149, 0.94))
	for i in 12:
		var x := fposmod(i * 397.0 + _t * (900.0 + i * 70.0), w + 500.0) - 250.0
		draw_line(Vector2(x, 60.0 + i * 26.0), Vector2(x + 220.0, 67.0 + i * 26.0), Color(0.498, 0.906, 0.863, 0.22), 4.0)
	Rig.begin(Transform2D.IDENTITY)
	Art.regent(self, Transform2D(0.0, Vector2(-2.2, 2.2), 0.0, Vector2(lerpf(2300.0, 1440.0, slide) - _t * 25.0, 880.0)),
		_t, 0.0, 0.0, false, awake)
	draw_set_transform_matrix(Transform2D.IDENTITY)
	draw_line(Vector2(0, 0), Vector2(w, SLANT), Color("7FE7DC"), 8.0)
	draw_line(Vector2(0, HEIGHT - SLANT), Vector2(w, HEIGHT), Color("7FE7DC"), 8.0)
	var at := Vector2(lerpf(-900.0, 130.0, slide) + _t * 18.0, 210.0)
	_text(at, data.title, 96, Color("E8F4EF"))
	_text(at + Vector2(4.0, 62.0), caption, 36, Color("FFC53D"))


func _text(at: Vector2, text: String, font_size: int, color: Color) -> void:
	var font := ThemeDB.fallback_font
	draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 14, Color("14121c"))
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
