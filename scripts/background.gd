extends Node2D
## 달빛 정원 배경 3레이어: 원경(하늘·달·성, 0.2) / 중경(아치·기둥·분수·나무, 0.5) / 근경(돌바닥·꽃밭, 1.0).
## 레이어마다 노드가 하나이고, 방이 바뀔 때만 다시 그린다. 카메라가 움직이면 노드 위치만 옮긴다.

const Room := preload("res://scripts/room_config.gd")
const Rig := preload("res://scripts/rig.gd")
const Fx := preload("res://scripts/fx.gd")
const FAR := preload("res://assets/sprites/bg_far.svg")
const FLOOR := preload("res://assets/sprites/bg_floor.svg")

const SPEED := {"far": 0.2, "mid": 0.5, "near": 1.0}   # 카메라가 1만큼 갈 때 화면에서 움직이는 양
const PAD := 40.0                 # 화면 흔들림 때 방 밖 빈 곳이 보이지 않게 더 그리는 여백
const HORIZON := Room.FLOOR_TOP - 40.0
const GLOW := Color("7FE7DC")
const MIST := Color("7FB2E5")

## 방마다 다른 중경 소품. 이 순서를 방 폭만큼 되풀이한다: [조각, 차지하는 폭]
const PROPS := [
	[["fence", 300], ["tree", 330], ["arch", 520], ["bush", 260], ["statue", 260], ["fence", 300], ["fountain", 480], ["lamp", 160]],
	[["pillar", 210], ["arch", 480], ["pillar", 210], ["bush_jade", 260], ["fountain", 480], ["tree", 340], ["statue", 260], ["lamp", 160]],
	[["tree", 340], ["pillar_broken", 200], ["statue", 260], ["pillar_broken", 200], ["arch", 520], ["lamp", 170], ["fence", 300], ["tree", 360]],
	[["pillar", 200], ["statue", 260], ["pillar", 200], ["fountain", 500], ["pillar", 200], ["statue", 260], ["pillar", 200], ["arch", 500]],
]

var variant := 0           # 방 번호. 중경 배치가 바뀐다
var exit_open := false:    # 방을 클리어하면 오른쪽 문이 열린다
	set(value):
		exit_open = value
		redraw()
var boss_gate := false     # 이 방의 문이 보스방 입구인가
var layers := {}           # 이름 → 노드


func _init() -> void:
	for id: String in SPEED:
		var layer := Node2D.new()
		layer.name = id.capitalize()
		layer.draw.connect(Callable(self, "_draw_" + id).bind(layer))
		add_child(layer)
		layers[id] = layer


func redraw() -> void:
	for id: String in layers:
		layers[id].queue_redraw()


func _process(_delta: float) -> void:
	scroll(view_left(self))


## 화면 왼쪽 끝의 월드 X(카메라의 부드러운 이동과 흔들림까지 포함한 실제 값)
static func view_left(node: CanvasItem) -> float:
	return -node.get_viewport().get_canvas_transform().origin.x


func scroll(left: float) -> void:
	for id: String in layers:
		layers[id].position.x = left * (1.0 - SPEED[id])


func _draw_far(layer: Node2D) -> void:
	layer.draw_texture(FAR, Vector2(-PAD, -PAD))


func _draw_mid(layer: Node2D) -> void:
	var span := Room.VIEW_SIZE.x + (Room.width - Room.VIEW_SIZE.x) * SPEED.mid + PAD * 2.0
	var ground := HORIZON + 14.0
	# 뒤쪽 생울타리: 어둡고 작게 겹쳐 깊이를 만든다
	var x := -PAD
	var i := 0
	while x < span + 150.0:
		var hedge := "bush" if (i + variant) % 3 else "bush_jade"
		_prop(layer, hedge, Vector2(x, ground), Vector2(1.15, 0.95 + 0.25 * (i % 2)), Color(0.55, 0.6, 0.85))
		x += 150.0
		i += 1
	_mist(layer, HORIZON - 170.0, HORIZON, span, 0.0, 0.32)
	x = 60.0 - variant * 90.0
	i = 0
	var row: Array = PROPS[variant % PROPS.size()]
	while x < span + 200.0:
		var item: Array = row[i % row.size()]
		_prop(layer, item[0], Vector2(x + item[1] * 0.5, ground), Vector2.ONE)
		x += item[1]
		i += 1
	x = 40.0
	i = variant
	while x < span + 150.0:   # 소품 밑동을 가리는 앞쪽 덤불
		_prop(layer, "bush_jade" if i % 2 else "bush", Vector2(x, ground + 12.0), Vector2(0.8, 0.6))
		x += 330.0 + 70.0 * (i % 3)
		i += 1
	_mist(layer, HORIZON - 90.0, HORIZON + 10.0, span, 0.0, 0.25)


func _prop(layer: Node2D, part: String, pos: Vector2, size: Vector2, tint := Color.WHITE) -> void:
	Rig.begin(Transform2D.IDENTITY)
	Rig.part(layer, "bg_mid", part, Rig.at(pos, 0.0, size), tint)
	layer.draw_set_transform_matrix(Transform2D.IDENTITY)


func _mist(layer: Node2D, top: float, bottom: float, span: float, from: float, to: float) -> void:
	var a := Color(MIST, from)
	var b := Color(MIST, to)
	layer.draw_polygon(PackedVector2Array([Vector2(-PAD, top), Vector2(span, top), Vector2(span, bottom), Vector2(-PAD, bottom)]),
		PackedColorArray([a, a, b, b]))


func _draw_near(layer: Node2D) -> void:
	var w := Room.width
	var x := -PAD
	while x < w + PAD:
		layer.draw_texture(FLOOR, Vector2(x, HORIZON))
		x += FLOOR.get_width()
	if boss_gate:
		var gate := Vector2(w - 330.0, HORIZON + 4.0)
		_prop(layer, "boss_gate", gate, Vector2.ONE)
		if exit_open:
			Fx.dot(layer, gate + Vector2(0.0, -190.0), 260.0, Color(GLOW, 0.75))
	x = -PAD
	while x < w + PAD:
		_strip(layer, "flowers", Vector2(x, HORIZON + 26.0))
		_strip(layer, "front", Vector2(x, Room.VIEW_SIZE.y + 12.0))
		x += 1200.0
	if exit_open:   # 열린 문에서 새어 나오는 빛
		var lit := Color(GLOW, 0.5)
		var none := Color(GLOW, 0.0)
		layer.draw_polygon(PackedVector2Array([Vector2(w - 330.0, HORIZON + 40.0), Vector2(w + PAD, HORIZON - 120.0),
			Vector2(w + PAD, Room.VIEW_SIZE.y), Vector2(w - 420.0, Room.VIEW_SIZE.y - 60.0)]), PackedColorArray([none, lit, lit, none]))
	_prop(layer, "gate_post", Vector2(-6.0, HORIZON + 30.0), Vector2.ONE)
	_prop(layer, "gate_post", Vector2(w + 6.0, HORIZON + 30.0), Vector2(-1.0, 1.0), Color(1.25, 1.4, 1.4) if exit_open else Color.WHITE)


func _strip(layer: Node2D, part: String, pos: Vector2) -> void:
	Rig.begin(Transform2D.IDENTITY)
	Rig.part(layer, "bg_garden", part, Rig.at(pos))
	layer.draw_set_transform_matrix(Transform2D.IDENTITY)
