extends Control
## 각성기 컷인(오리지널): 비스듬한 띠 안에 사수가 크게 지나가고 포구에 빛이 모인다.

const PlayerBody := preload("res://scripts/player_body.gd")

const Fx := preload("res://scripts/fx.gd")

const TOP := 250.0
const HEIGHT := 480.0
const SLANT := 90.0

var duration := 1.0
var _t := 0.0
var _hero: Node2D


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	position = Vector2(0.0, TOP)
	size = Vector2(1920.0, HEIGHT)
	clip_contents = true
	_hero = PlayerBody.new()
	_hero.scale = Vector2.ONE * 2.9
	add_child(_hero)
	_layout()


func _physics_process(delta: float) -> void:
	_t += delta
	if _t >= duration:
		queue_free()
		return
	_layout()
	queue_redraw()


func _layout() -> void:
	var k := clampf(_t / duration, 0.0, 1.0)
	var slide := 1.0 - pow(1.0 - clampf(k / 0.25, 0.0, 1.0), 3.0)
	_hero.position = Vector2(lerpf(-500.0, 700.0, slide) + k * 90.0, 800.0)
	modulate.a = minf(1.0, k / 0.08) * minf(1.0, (1.0 - k) / 0.1)


func _draw() -> void:
	var k := _t / duration
	var w := size.x
	draw_colored_polygon(PackedVector2Array([Vector2(0, SLANT), Vector2(w, 0), Vector2(w, HEIGHT - SLANT),
		Vector2(0, HEIGHT)]), Color(0.106, 0.165, 0.29, 0.95))
	for i in 16:   # 속도선
		var y := 50.0 + i * 25.0
		var x := fposmod(i * 397.0 - _t * (1800.0 + i * 90.0), w + 500.0) - 250.0
		draw_line(Vector2(x, y), Vector2(x + 250.0, y - 12.0), Color(0.498, 0.906, 0.863, 0.35), 4.0)
	draw_line(Vector2(0, SLANT), Vector2(w, 0), Color("7FE7DC"), 8.0)
	draw_line(Vector2(0, HEIGHT), Vector2(w, HEIGHT - SLANT), Color("7FE7DC"), 8.0)
	var muzzle := _hero.position + Vector2(116.0, -122.0) * _hero.scale.x
	var charge := k * k * 210.0
	Fx.dot(self, muzzle, charge * 2.0, Color(1.0, 0.54, 0.21, 0.6))
	Fx.dot(self, muzzle, charge * 1.2, Color(1.0, 0.77, 0.24, 0.9))
	Fx.dot(self, muzzle, charge * 0.7, Color(1.0, 0.97, 0.8, 1.0))
