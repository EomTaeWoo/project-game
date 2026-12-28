extends Node2D
## 임시 배경: 밤하늘 그라데이션 + 달 + 바닥 격자. 방 전체 폭(Room.width)을 월드 좌표로 그린다.
## 패럴랙스 3레이어는 단계 6에서 만든다.

const Room := preload("res://scripts/room_config.gd")

const SKY_TOP := Color("0B1026")
const SKY_BOTTOM := Color("1B2A4A")
const FLOOR := Color("3A3F4B")
const GRID := Color("565D6D")
const BELT_EDGE := Color(0.498, 0.906, 0.863, 0.55)   # #7FE7DC 반투명
const GRID_STEP := 120.0
var exit_open := false:    # 방을 클리어하면 오른쪽 문이 열린다
	set(value):
		exit_open = value
		queue_redraw()
var last_room := false     # 마지막 방의 문은 보스방 입구

const PAD := 40.0   # 화면 흔들림 때 방 밖 빈 곳이 보이지 않게 더 그리는 여백


func _draw() -> void:
	var w := Room.width
	var horizon := Room.FLOOR_TOP - 40.0
	# 하늘
	draw_polygon(
		PackedVector2Array([Vector2(-PAD, -PAD), Vector2(w + PAD, -PAD), Vector2(w + PAD, horizon), Vector2(-PAD, horizon)]),
		PackedColorArray([SKY_TOP, SKY_TOP, SKY_BOTTOM, SKY_BOTTOM]))
	# 달
	draw_circle(Vector2(1500, 230), 150.0, Color(0.5, 0.9, 0.86, 0.06))
	draw_circle(Vector2(1500, 230), 95.0, Color("e8f4ef"))
	# 바닥(벨트 위쪽 여백 포함)
	draw_rect(Rect2(-PAD, horizon, w + PAD * 2.0, Room.VIEW_SIZE.y - horizon + PAD), FLOOR)
	# 격자: 세로선은 원근 느낌으로 아래로 갈수록 바깥으로 벌어지게
	var x := 0.0
	while x <= w:
		draw_line(Vector2(x, horizon), Vector2(x + (x - w * 0.5) * 0.04, Room.VIEW_SIZE.y), GRID, 2.0)
		x += GRID_STEP
	var y := horizon + 40.0
	while y < Room.VIEW_SIZE.y:
		draw_line(Vector2(0, y), Vector2(w, y), GRID, 2.0)
		y += GRID_STEP * 0.5
	# 벨트(이동 가능 영역) 경계 표시
	draw_line(Vector2(0, Room.FLOOR_TOP), Vector2(w, Room.FLOOR_TOP), BELT_EDGE, 3.0)
	draw_line(Vector2(0, Room.FLOOR_BOTTOM), Vector2(w, Room.FLOOR_BOTTOM), BELT_EDGE, 3.0)
	# 방 경계
	draw_rect(Rect2(-PAD, -PAD, PAD + 12, Room.VIEW_SIZE.y + PAD * 2.0), Color("C9A227"))
	draw_rect(Rect2(w - 12, -PAD, PAD + 12, Room.VIEW_SIZE.y + PAD * 2.0), Color("7FE7DC") if exit_open else Color("C9A227"))
	if exit_open:
		for i in 6:   # 열린 문에서 새어 나오는 빛
			draw_rect(Rect2(w - 12 - 30.0 * (i + 1), horizon, 30.0 * (i + 1), Room.VIEW_SIZE.y - horizon + PAD),
				Color(0.498, 0.906, 0.863, 0.05))
	if last_room:
		_draw_boss_gate(Vector2(w - 230.0, horizon))


## 보스방 입구(단계 4에서 이어진다)
func _draw_boss_gate(base: Vector2) -> void:
	var stone := Color("565D6D")
	draw_rect(Rect2(base + Vector2(-150, -330), Vector2(300, 330)), Color("0B1026"))
	if exit_open:
		draw_rect(Rect2(base + Vector2(-110, -290), Vector2(220, 290)), Color(0.18, 0.77, 0.71, 0.35))
	for x in [-170.0, 120.0]:
		draw_rect(Rect2(base + Vector2(x, -350), Vector2(50, 350)), stone)
	draw_rect(Rect2(base + Vector2(-190, -390), Vector2(380, 50)), stone.lightened(0.1))
	draw_circle(base + Vector2(0, -365), 34.0, Color("7FE7DC") if exit_open else Color("C9A227"))
