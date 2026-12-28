extends Node2D
## 보스 2단계 아레나: 달빛 바다(임시 도형). 평소 배경 위에 덮어 1초 동안 나타난다.
## 캐릭터 반사와 라이팅 마감은 단계 6에서 한다.

const Room := preload("res://scripts/room_config.gd")
const Data := preload("res://data/boss_data.gd")
const PAD := 40.0
const TEAL := Color("7FE7DC")

var level := 0.0       # 0 = 평소 배경, 1 = 달빛 바다
var shown := false
var _t := 0.0


func _ready() -> void:
	visible = false


func reveal() -> void:
	shown = true


func reset() -> void:
	shown = false
	level = 0.0
	visible = false


func _process(delta: float) -> void:
	if not shown:
		return
	_t += delta
	level = minf(1.0, level + delta / Data.ARENA_FADE)
	visible = true
	modulate.a = level
	queue_redraw()


func _draw() -> void:
	var w := Room.width
	var horizon := Room.FLOOR_TOP - 40.0
	var bottom := Room.VIEW_SIZE.y + PAD
	_gradient(-PAD, horizon, Color("061126"), Color("14506B"))
	for band in 3:   # 오로라
		var top := PackedVector2Array()
		var low := PackedVector2Array()
		for i in 33:
			var x := -PAD + (w + PAD * 2.0) * i / 32.0
			var y := 110.0 + band * 62.0 + sin(x * 0.0032 + band * 1.7 + _t * 0.5) * 44.0
			top.append(Vector2(x, y))
			low.append(Vector2(x, y + 120.0))
		var glow: Color = [Color("2EC4B6"), Color("9B59B6"), Color("7FE7DC")][band]
		for i in 32:
			draw_primitive(PackedVector2Array([top[i], top[i + 1], low[i + 1], low[i]]),
				PackedColorArray([Color(glow, 0.0), Color(glow, 0.0), Color(glow, 0.2), Color(glow, 0.2)]), PackedVector2Array())
	var moon := Vector2(w * 0.5, 330.0)
	for i in 3:
		draw_circle(moon, 330.0 - i * 36.0, Color(TEAL, 0.05))
	draw_circle(moon, 210.0, Color("E8F4EF"))
	for crater: Vector3 in [Vector3(-70, -50, 38), Vector3(60, 30, 52), Vector3(-30, 90, 26), Vector3(90, -80, 20)]:
		draw_circle(moon + Vector2(crater.x, crater.y), crater.z, Color("CBDDDC"))
	_gradient(horizon, bottom, Color("17566B"), Color("0A2340"))
	draw_line(Vector2(-PAD, horizon), Vector2(w + PAD, horizon), Color(TEAL, 0.8), 4.0)
	for i in 15:   # 물에 비친 달
		var y := horizon + 14.0 + i * 34.0
		var half := 200.0 - i * 5.0 + sin(_t * 2.0 + i * 1.3) * 26.0
		draw_line(Vector2(moon.x - half, y), Vector2(moon.x + half, y), Color(0.91, 0.96, 0.94, 0.17), 11.0)
	for i in 70:   # 잔물결
		var y := horizon + 18.0 + fposmod(i * 61.0, bottom - horizon - 30.0)
		var x := fposmod(i * 487.0 + _t * (14.0 + i % 5 * 7.0), w)
		draw_line(Vector2(x, y), Vector2(x + 70.0 + i % 4 * 30.0, y), Color(TEAL, 0.2), 3.0)
	for y in [Room.FLOOR_TOP, Room.FLOOR_BOTTOM]:
		draw_line(Vector2(0, y), Vector2(w, y), Color(TEAL, 0.5), 3.0)
	for x in [-PAD, w - 12.0]:   # 방 경계
		draw_rect(Rect2(x, -PAD, PAD + 12.0, bottom + PAD), Color("C9A227"))


func _gradient(top: float, bottom: float, from: Color, to: Color) -> void:
	var w := Room.width + PAD
	draw_polygon(PackedVector2Array([Vector2(-PAD, top), Vector2(w, top), Vector2(w, bottom), Vector2(-PAD, bottom)]),
		PackedColorArray([from, from, to, to]))
