extends Node2D
## 보스 2단계 아레나이자 타이틀 배경: 달빛 바다. 평소 배경 위에 덮어 1초 동안 나타난다.
## 하늘은 카메라의 0.2배로 움직이고, 물결과 달그림자는 매 프레임 그린다. 캐릭터의 물그림자는 rig.gd가 그린다.

const Room := preload("res://scripts/room_config.gd")
const Data := preload("res://data/boss_data.gd")
const Rig := preload("res://scripts/rig.gd")
const Fx := preload("res://scripts/fx.gd")
const Background := preload("res://scripts/background.gd")
const SKY := preload("res://assets/sprites/bg_sea.svg")
const SKY_SPEED := 0.2
const MOON_X := 1130.0       # 그림 안에서 달의 가로 위치
const PAD := 40.0
const HORIZON := Room.FLOOR_TOP - 40.0
const TEAL := Color("7FE7DC")

var level := 0.0       # 0 = 평소 배경, 1 = 달빛 바다
var shown := false
var _t := 0.0


func _ready() -> void:
	visible = false


func _exit_tree() -> void:
	Rig.reflection = 0.0


func reveal() -> void:
	shown = true


func reset() -> void:
	shown = false
	level = 0.0
	visible = false
	Rig.reflection = 0.0


func _process(delta: float) -> void:
	if not shown:
		return
	_t += delta
	level = minf(1.0, level + delta / Data.ARENA_FADE)
	visible = true
	modulate.a = level
	if get_canvas_layer_node() == null:   # 타이틀 배경에는 비칠 캐릭터가 없다
		Rig.reflection = level
	queue_redraw()


func _draw() -> void:
	var w := Room.width
	var bottom := Room.VIEW_SIZE.y + PAD
	var left := 0.0 if get_canvas_layer_node() else Background.view_left(self)
	var sky_x := left * (1.0 - SKY_SPEED) - PAD
	draw_texture(SKY, Vector2(sky_x, -PAD))
	_aurora(left)
	draw_polygon(PackedVector2Array([Vector2(-PAD, HORIZON), Vector2(w + PAD, HORIZON), Vector2(w + PAD, bottom), Vector2(-PAD, bottom)]),
		PackedColorArray([Color("2f8ba0"), Color("2f8ba0"), Color("0b2146"), Color("0b2146")]))
	var moon := sky_x + MOON_X
	var dot := Fx.soft_dot()
	draw_texture_rect(dot, Rect2(moon - 520.0, HORIZON - 60.0, 1040.0, 620.0), false, Color(0.75, 0.95, 1.0, 0.28))
	for i in 17:   # 물에 비친 달: 아래로 갈수록 넓어지는 물결 조각
		var y := HORIZON + 10.0 + i * i * 1.75
		var half := 130.0 + i * 9.0 + sin(_t * 1.8 + i * 1.3) * 34.0
		var x := moon + sin(_t * 1.1 + i * 2.2) * 22.0
		draw_texture_rect(dot, Rect2(x - half, y - 5.0 - i * 0.6, half * 2.0, 10.0 + i * 1.6), false, Color(1.0, 0.97, 0.88, 0.62 - i * 0.02))
	for i in 64:   # 잔물결
		var k := fposmod(i * 0.6180339, 1.0)
		var y := HORIZON + 12.0 + k * k * (bottom - HORIZON - 30.0)
		var x := left - 160.0 + fposmod(i * 487.0 + _t * (10.0 + i % 5 * 6.0) - left, Room.VIEW_SIZE.x + 320.0)
		var half := 40.0 + 70.0 * k + i % 4 * 14.0
		draw_texture_rect(dot, Rect2(x - half, y, half * 2.0, 5.0 + 5.0 * k), false, Color(TEAL, 0.28 + 0.2 * sin(_t * 1.5 + i)))
	draw_line(Vector2(-PAD, HORIZON), Vector2(w + PAD, HORIZON), Color("d8fffa"), 3.0)
	if get_canvas_layer_node():
		return
	for y in [Room.FLOOR_TOP, Room.FLOOR_BOTTOM]:   # 벨트 경계: 물 위로 드러난 빛줄기
		draw_line(Vector2(0.0, y), Vector2(w, y), Color(TEAL, 0.45), 3.0)
	for side in [[-6.0, 1.0], [w + 6.0, -1.0]]:      # 물에 잠긴 문기둥
		Rig.begin(Transform2D.IDENTITY)
		Rig.part(self, "bg_mid", "gate_post", Rig.at(Vector2(side[0], HORIZON + 30.0), 0.0, Vector2(side[1], 1.0)), Color(0.7, 1.05, 1.1))
	draw_set_transform_matrix(Transform2D.IDENTITY)


func _aurora(left: float) -> void:
	for band in 3:
		var glow: Color = [Color("2EC4B6"), Color("9B7EDE"), Color("7FE7DC")][band]
		var pts := PackedVector2Array()
		var cols := PackedColorArray()
		for i in 25:
			var x := -PAD + (Room.VIEW_SIZE.x + PAD * 2.0) * i / 24.0
			pts.append(Vector2(left + x, 70.0 + band * 58.0 + sin(x * 0.0032 + band * 1.7 + _t * 0.5) * 44.0))
			cols.append(Color(glow, 0.0))
		for i in range(24, -1, -1):
			var ray := 0.5 + 0.5 * sin(i * 1.9 + _t * 0.7 + band)
			pts.append(pts[i] + Vector2(0.0, 110.0 + 50.0 * ray))
			cols.append(Color(glow, 0.12 + 0.22 * ray))
		draw_polygon(pts, cols)
