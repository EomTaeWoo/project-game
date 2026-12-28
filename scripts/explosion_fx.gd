extends Node2D
## 폭발(0.4초): 빛 고리 + 불꽃 갈래 + 튀는 파편. 앞쪽은 얇게 그려 캐릭터가 비쳐 보이게 하고,
## 넓은 빛은 Fx.glow가 장판보다 아래 레이어에 깐다.

const Fx := preload("res://scripts/fx.gd")
const HOT := Color("FFF3B0")
const GOLD := Color("FFC53D")
const ORANGE := Color("FF8A35")

var radius := 280.0
var life := 0.4
var _t := 0.0
var _angle := randf() * TAU


func _ready() -> void:
	material = Fx.additive()


func _process(delta: float) -> void:
	_t += delta
	if _t >= life:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var k := _t / life
	var out := 1.0 - pow(1.0 - k, 3.0)
	var a := 1.0 - k
	var r := radius * (0.25 + 0.75 * out)
	Fx.dot(self, Vector2.ZERO, r * 1.05, Color(ORANGE, 0.30 * a * minf(1.0, 420.0 / radius)))
	Fx.dot(self, Vector2.ZERO, r * 0.6, Color(HOT, 0.75 * a * a * minf(1.0, 300.0 / radius)))
	for i in 7:   # 부풀어 오르는 불덩이
		var way := Vector2.from_angle(_angle + TAU * i / 7.0)
		Fx.dot(self, way * r * 0.5, r * 0.34 * (0.6 + 0.4 * a), Color(GOLD, 0.34 * a))
	for i in 16:   # 뾰족한 불꽃 갈래: 노란 중심에서 주황 끝으로
		var way := Vector2.from_angle(_angle + TAU * i / 16.0)
		var side := way.orthogonal() * r * 0.05 * a
		var tip := way * r * (1.04 if i % 2 == 0 else 0.74)
		draw_primitive(PackedVector2Array([way * r * 0.34 - side, tip, way * r * 0.34 + side]),
			PackedColorArray([Color(HOT, 0.8 * a), Color(ORANGE, 0.0), Color(HOT, 0.8 * a)]), PackedVector2Array())
	draw_arc(Vector2.ZERO, r, 0.0, TAU, 56, Color(GOLD, 0.35 * a), 30.0 * a + 2.0, true)
	draw_arc(Vector2.ZERO, r, 0.0, TAU, 56, Color(HOT, 0.9 * a), 8.0 * a + 1.5, true)
	draw_arc(Vector2.ZERO, r * 0.72, 0.0, TAU, 48, Color(ORANGE, 0.45 * a), 6.0 * a + 1.0, true)
	for i in 12:   # 파편: 돌면서 날아가 떨어진다
		var way := Vector2.from_angle(_angle * 2.0 + i * 2.4)
		var at := way * radius * (0.35 + 0.95 * out) * (0.7 + 0.3 * (i % 3) / 2.0) + Vector2(0.0, 150.0 * k * k)
		var spin := Vector2.from_angle(_angle + i + k * 9.0) * (9.0 + i % 4 * 4.0) * (0.4 + 0.6 * a)
		draw_colored_polygon(PackedVector2Array([at + spin, at + spin.orthogonal() * 0.6, at - spin * 0.8, at - spin.orthogonal() * 0.5]),
			Color(HOT.lerp(ORANGE, k), minf(1.0, a * 1.6)))
