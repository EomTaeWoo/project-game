extends Node2D
## 전기 충격파(0.35초). 바닥 타원 고리가 판정 범위까지 퍼지고, 번개 줄기가 뻗는다.

const CYAN := Color("7FE7DC")

var radius := Vector2(330.0, 140.0)
var life := 0.35
var _t := 0.0
var _bolts: Array[PackedVector2Array] = []
var _reroll := 0.0


func _ready() -> void:
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	material = mat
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
	for i in 10:
		var ang := TAU * i / 10.0 + randf_range(-0.2, 0.2)
		var pts := PackedVector2Array([Vector2(0.0, -90.0)])
		var end := Vector2(cos(ang) * radius.x, sin(ang) * radius.y)
		for j in range(1, 7):
			pts.append(pts[0].lerp(end, j / 6.0) + Vector2(randf_range(-22, 22), randf_range(-22, 22)))
		_bolts.append(pts)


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
		draw_polyline(pts, Color(CYAN, 0.8 * a), 12.0 - ring * 5.0)
	for pts in _bolts:
		draw_polyline(pts, Color(0.18, 0.77, 0.71, 0.45 * a), 11.0)
		draw_polyline(pts, Color(0.9, 1.0, 1.0, 0.85 * a), 3.0)
