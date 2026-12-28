extends Node2D
## 초승달 궤적탄. 같은 라인의 적을 관통하며 적마다 한 번씩 때리고, 0.3초짜리 잔상을 남긴다.
## 원점은 바닥 위치(깊이 판정 기준). 그림이 커도 깊이가 어긋난 적은 맞지 않는다.

const Hit := preload("res://scripts/hit_resolver.gd")
const Room := preload("res://scripts/room_config.gd")
const Fx := preload("res://scripts/fx.gd")

const HEIGHT := 120.0
const RADIUS := 135.0
const TRAIL := 0.3
const EDGE := Color("D9C2FF")
const CORE := Color("9B59F0")

var player: Node2D
var skill: Dictionary
var dir := 1
var _hit := {}
var _travelled := 0.0
var _start_x := 0.0
var _flying := true
var _ghosts: Array[Vector2] = []   # x = 지나온 월드 X, y = 지난 시간


func _ready() -> void:
	material = Fx.additive()
	_start_x = position.x


func _physics_process(delta: float) -> void:
	for i in _ghosts.size():
		_ghosts[i].y += delta
	_ghosts = _ghosts.filter(func(g: Vector2) -> bool: return g.y < TRAIL)
	if _flying:
		_fly(skill.speed * delta)
	elif _ghosts.is_empty():
		queue_free()
	queue_redraw()


func _fly(step: float) -> void:
	_ghosts.append(Vector2(position.x, 0.0))
	var from := position.x
	position.x += dir * step
	_travelled += step
	for enemy in get_tree().get_nodes_in_group("enemies"):
		var id: int = enemy.get_instance_id()
		if _hit.has(id) or not enemy.can_be_hit() or not Hit.same_line(enemy, position.y):
			continue
		if (enemy.position.x - _start_x) * dir < -20.0:   # 쏜 자리보다 뒤에 있는 적은 제외(기본공격과 같은 여유)
			continue
		var lo: float = minf(from, position.x) - enemy.half_width - 30.0
		var hi: float = maxf(from, position.x) + enemy.half_width + 30.0
		if enemy.position.x >= lo and enemy.position.x <= hi:
			_hit[id] = true
			Hit.strike(player, enemy, dir, skill.hit)
	if _travelled >= skill.range or position.x < 0.0 or position.x > Room.width:
		_flying = false


func _draw() -> void:
	for i in range(0, _ghosts.size(), 3):
		var g := _ghosts[i]
		_moon(Vector2(g.x - position.x, -HEIGHT), 0.13 * (1.0 - g.y / TRAIL), false)
	if _flying:
		Fx.dot(self, Vector2(dir * 60.0, -HEIGHT), 210.0, Color(CORE, 0.5))
		_moon(Vector2(0.0, -HEIGHT), 0.95, true)
		for i in 6:   # 뒤로 흩어지는 달빛 조각
			var k := fposmod(_travelled * 0.004 + i / 6.0, 1.0)
			Fx.dot(self, Vector2(dir * (70.0 - 190.0 * k), -HEIGHT + sin(i * 2.6) * 110.0), 13.0 * (1.0 - k) + 3.0, Color(EDGE, 1.0 - k))


## 바깥 호와 안쪽 호 사이를 채운 초승달
func _moon(c: Vector2, alpha: float, edge: bool) -> void:
	var outer := PackedVector2Array()
	var inner := PackedVector2Array()
	for i in 21:
		var a := lerpf(-1.35, 1.35, float(i) / 20.0)
		outer.append(c + Vector2(cos(a) * RADIUS * dir, sin(a) * RADIUS))
		var thick := 62.0 * cos(a / 1.35 * PI * 0.5) + 1.0
		inner.append(outer[i] - Vector2(thick * dir, 0.0))
	var pts := outer.duplicate()
	inner.reverse()
	pts.append_array(inner)
	var cols := PackedColorArray()   # 바깥날은 밝은 보라, 안쪽은 짙은 보라
	for i in pts.size():
		cols.append(Color(EDGE if i < 21 else CORE, alpha))
	draw_polygon(pts, cols)
	if edge:
		draw_polyline(outer, Color(EDGE, alpha), 10.0, true)
		draw_polyline(outer, Color(1.0, 1.0, 1.0, alpha), 4.0, true)
