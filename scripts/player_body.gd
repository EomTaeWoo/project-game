extends Node2D
## 임시 플레이어 그림(오리지널 SD 사수 실루엣). 스프라이트 제작 전까지 코드로 그린다.
## 원점은 발바닥 중앙, 오른쪽을 바라보는 모습. 좌우 반전은 부모가 scale.x로 처리한다.

const OUTLINE := Color("14121c")
const COAT := Color("2EC4B6")
const COAT_DARK := Color("1d8f85")
const SKIN := Color("f2d6bd")
const HAIR := Color("6C3483")
const CANNON := Color("565D6D")
const GLOW := Color("FFC53D")

var moving := false
var _time := 0.0


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	var step := sin(_time * 12.0) if moving else 0.0
	var bob := absf(step) * 6.0 if moving else sin(_time * 2.5) * 2.0
	# 다리
	_box(Rect2(-26 + step * 10.0, -70, 22, 70), Color("2a2f3b"))
	_box(Rect2(4 - step * 10.0, -70, 22, 70), Color("323846"))
	# 몸통(코트)
	_box(Rect2(-36, -150 - bob, 72, 86), COAT)
	_box(Rect2(-36, -150 - bob, 18, 86), COAT_DARK)
	# 머리(2.5등신이라 크게)
	var head := Vector2(4, -196 - bob)
	draw_circle(head, 50.0, OUTLINE)
	draw_circle(head, 45.0, SKIN)
	draw_colored_polygon(_half_disc(head + Vector2(-4, -6), 49.0), HAIR)   # 앞머리(위쪽 반원)
	draw_circle(head + Vector2(-38, 4), 16.0, HAIR)                        # 뒷머리
	draw_circle(head + Vector2(22, 8), 6.0, OUTLINE)    # 눈: 바라보는 방향 표시
	draw_line(head + Vector2(18, 26), head + Vector2(30, 24), OUTLINE, 3.0)
	# 어깨에 멘 중화기(몸보다 크게 과장)
	var cannon := Rect2(-70, -158 - bob, 170, 42)
	_box(cannon, CANNON)
	_box(Rect2(cannon.end.x - 14, cannon.position.y - 6, 26, 58), Color("3A3F4B"))
	draw_rect(Rect2(cannon.position.x + 40, cannon.position.y + 16, 50, 14), GLOW)


func _box(rect: Rect2, fill: Color) -> void:
	draw_rect(rect.grow(4.0), OUTLINE)
	draw_rect(rect, fill)


func _half_disc(center: Vector2, r: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in 13:
		var a := PI + PI * float(i) / 12.0
		pts.append(center + Vector2(cos(a), sin(a)) * r)
	return pts
