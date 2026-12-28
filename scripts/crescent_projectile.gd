extends Node2D
## 초승달 궤적탄. 같은 라인의 적을 관통하며 적마다 한 번씩 때리고, 0.3초짜리 잔상을 남긴다.
## 원점은 바닥 위치(깊이 판정 기준). 그림이 커도 깊이가 어긋난 적은 맞지 않는다.

const Hit := preload("res://scripts/hit_resolver.gd")
const Room := preload("res://scripts/room_config.gd")

const HEIGHT := 120.0
const RADIUS := 135.0
const TRAIL := 0.3
const EDGE := Color("7FE7DC")
const CORE := Color("2EC4B6")

var player: Node2D
var skill: Dictionary
var dir := 1
var _hit := {}
var _travelled := 0.0
var _start_x := 0.0
var _flying := true
var _ghosts: Array[Vector2] = []   # x = 지나온 월드 X, y = 지난 시간


func _ready() -> void:
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	material = mat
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
	if _travelled >= skill.range or position.x < 0.0 or position.x > Room.ROOM_WIDTH:
		_flying = false


func _draw() -> void:
	for i in range(0, _ghosts.size(), 3):
		var g := _ghosts[i]
		_moon(Vector2(g.x - position.x, -HEIGHT), 0.13 * (1.0 - g.y / TRAIL), false)
	if _flying:
		_moon(Vector2(0.0, -HEIGHT), 0.85, true)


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
	draw_colored_polygon(pts, Color(CORE, alpha))
	if edge:
		draw_polyline(outer, Color(EDGE, alpha), 9.0)
		draw_polyline(outer, Color(1.0, 1.0, 1.0, alpha), 4.0)
