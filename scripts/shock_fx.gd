extends Node2D
## 전기 충격파(0.35초). 바닥 타원 고리가 판정 범위까지 퍼지고, 청백색 가지 번개가 뻗는다.

const Fx := preload("res://scripts/fx.gd")
const CYAN := Color("7FE7DC")
const BLUE := Color("4AA8FF")
const WHITE := Color("F2FFFF")

var radius := Vector2(330.0, 140.0)
var life := 0.35
var _t := 0.0
var _bolts: Array[PackedVector2Array] = []
var _twigs: Array[PackedVector2Array] = []
var _reroll := 0.0


func _ready() -> void:
	material = Fx.additive()
	_make_bolts()


func _process(delta: float) -> void:
	_t += delta
	_reroll += delta
	if _t >= life:
		queue_free()
		return
	if _reroll > 0.05:
		_reroll = 0.0
		_make_bolts()
	queue_redraw()


func _make_bolts() -> void:
	_bolts.clear()
	_twigs.clear()
	for i in 9:
		var ang := TAU * i / 9.0 + randf_range(-0.2, 0.2)
		var start := Vector2(0.0, -100.0)
		var end := Vector2(cos(ang) * radius.x, sin(ang) * radius.y)
		var pts := _zigzag(start, end, 8, 24.0)
		_bolts.append(pts)
		for j in [3, 5]:   # 가지
			var way := (end - start).normalized().rotated(randf_range(0.5, 1.0) * (1.0 if j == 3 else -1.0))
			_twigs.append(_zigzag(pts[j], pts[j] + way * randf_range(60.0, 120.0), 4, 12.0))


func _zigzag(from: Vector2, to: Vector2, steps: int, jitter: float) -> PackedVector2Array:
	var pts := PackedVector2Array([from])
	var side := (to - from).normalized().orthogonal()
	for j in range(1, steps + 1):
		pts.append(from.lerp(to, float(j) / steps) + side * (randf_range(-jitter, jitter) if j < steps else 0.0))
	return pts


func _draw() -> void:
	var k := _t / life
	var a := 1.0 - k
	var grow := 1.0 - pow(1.0 - minf(1.0, k * 1.6), 2.0)
	for ring in 2:
		var s := grow * (1.0 - 0.28 * ring)
		var pts := PackedVector2Array()
		for i in 49:
			var ang := TAU * i / 48.0
			pts.append(Vector2(cos(ang) * radius.x, sin(ang) * radius.y) * s)
		draw_polyline(pts, Color(BLUE, 0.4 * a), 26.0 - ring * 10.0, true)
		draw_polyline(pts, Color(CYAN, 0.9 * a), 9.0 - ring * 4.0, true)
	Fx.dot(self, Vector2(0.0, -100.0), 120.0 * (0.6 + 0.4 * a), Color(CYAN, 0.7 * a))
	for pts in _bolts:
		draw_polyline(pts, Color(BLUE, 0.35 * a), 20.0, true)
		draw_polyline(pts, Color(CYAN, 0.75 * a), 9.0, true)
		draw_polyline(pts, Color(WHITE, a), 3.5, true)
		Fx.dot(self, pts[pts.size() - 1], 34.0, Color(CYAN, 0.8 * a))
	for pts in _twigs:
		draw_polyline(pts, Color(CYAN, 0.5 * a), 6.0, true)
		draw_polyline(pts, Color(WHITE, 0.9 * a), 2.2, true)
