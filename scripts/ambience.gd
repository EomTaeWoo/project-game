extends Node2D
## 공기 연출: 바닥 안개, 반딧불, 꽃잎. 화면을 따라다니며 장판 아래 레이어에 그려 싸움을 가리지 않는다.
## 파티클 노드를 쓰지 않고 시간 함수로 자리를 정한다(부드러운 점 하나를 재사용해 한 번에 그려진다).

const Fx := preload("res://scripts/fx.gd")
const Background := preload("res://scripts/background.gd")
const Room := preload("res://scripts/room_config.gd")
const FIREFLIES := 22
const PETALS := 16

var _t := 0.0


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	var left := Background.view_left(self)
	var span := Room.VIEW_SIZE.x + 400.0
	for i in 5:   # 안개
		var x := left - 200.0 + fposmod(i * 470.0 + _t * (9.0 + i * 3.0) - left * 0.8, span)
		draw_texture_rect(Fx.soft_dot(), Rect2(x - 420.0, 500.0 + (i % 3) * 38.0, 840.0, 130.0), false, Color(0.5, 0.7, 0.9, 0.13))
	for i in PETALS:
		var fall := 26.0 + i % 5 * 8.0
		var x := left - 200.0 + fposmod(i * 331.0 - _t * (30.0 + i % 4 * 12.0) - left * 0.9 + sin(_t + i) * 30.0, span)
		var y := fposmod(i * 197.0 + _t * fall, 1000.0)
		var turn := sin(_t * 1.8 + i * 2.1)
		draw_set_transform(Vector2(x, y), _t * 0.8 + i, Vector2(1.0, 0.35 + 0.65 * absf(turn)))
		draw_colored_polygon(PackedVector2Array([Vector2(-8, 0), Vector2(-2, -5), Vector2(8, 0), Vector2(-2, 5)]), Color(0.8, 0.71, 1.0, 0.55))
	draw_set_transform_matrix(Transform2D.IDENTITY)
	for i in FIREFLIES:
		var x := left - 200.0 + fposmod(i * 263.0 + sin(_t * 0.5 + i) * 70.0 - left * (0.7 + 0.3 * (i % 2)), span)
		var y := 400.0 + fposmod(i * 149.0, 580.0) + sin(_t * 0.9 + i * 1.7) * 26.0
		var on := pow(0.5 + 0.5 * sin(_t * (1.1 + i % 4 * 0.3) + i * 2.4), 2.0)
		Fx.dot(self, Vector2(x, y), 17.0, Color(0.65, 1.0, 0.75, 0.45 * on))
		Fx.dot(self, Vector2(x, y), 5.0, Color(0.95, 1.0, 0.85, on))
