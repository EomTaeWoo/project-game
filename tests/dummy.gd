extends "res://scripts/enemy.gd"
## 훈련용 더미. 체력이 다하면 다시 채우고 일어난다. 테스트용 훈련장(tests/training_room.tscn)에서만 쓴다.
## attacks = true인 더미는 주기적으로 공격 모션만 취한다(Counter 판정 확인용, 플레이어를 때리지 않음).
## facing 쪽에 눈(바이저)을 그려 등 뒤를 알아볼 수 있게 한다.

const ARM := Color("FF6B35")

@export var attacks := false

var _attack_timer := 0.0


func _ready() -> void:
	super()
	_attack_timer = randf_range(0.8, Combat.DUMMY_ATTACK_INTERVAL)


func _act(delta: float) -> void:
	match state:
		"idle":
			if attacks:
				_attack_timer -= delta
				if _attack_timer <= 0.0:
					state = "windup"
					state_time = 0.0
		"windup":
			if state_time >= Combat.DUMMY_WINDUP:
				state = "strike"
				state_time = 0.0
		"strike":
			if state_time >= Combat.DUMMY_STRIKE:
				_to_idle()


func _to_idle() -> void:
	super()
	if hp <= 0:
		hp = max_hp   # 훈련용: 체력이 다하면 다시 채운다
	_attack_timer = Combat.DUMMY_ATTACK_INTERVAL


func _draw_body(offset: Vector2, body_col: Color, line_col: Color, white: bool) -> void:
	var rect := Rect2(Vector2(-size.x * 0.5, -size.y) + offset, size)
	draw_rect(rect.grow(4.0), line_col)
	draw_rect(rect, body_col)
	# 바이저(바라보는 쪽 표시)
	var visor_x := rect.position.x + size.x * (0.62 if facing > 0 else 0.08)
	draw_rect(Rect2(visor_x, rect.position.y + 28.0, size.x * 0.3, 16.0), Color.WHITE if white else Color("7FE7DC"))
	# 공격 모션(팔): windup은 뒤로 들어 올리고, strike는 앞으로 내지른다.
	if state == "windup" or state == "strike":
		var k := state_time / Combat.DUMMY_WINDUP if state == "windup" else 1.0
		var shoulder := rect.position + Vector2(size.x * (0.5 + 0.35 * facing), 60.0)
		var tip := shoulder + (Vector2(-facing * 30.0, -150.0 * k) if state == "windup"
			else Vector2(facing * 150.0, 10.0))
		draw_line(shoulder, tip, line_col, 30.0)
		draw_line(shoulder, tip, Color.WHITE if white else ARM, 20.0)
		if state == "windup":   # 공격 예고 표시
			draw_string(ThemeDB.fallback_font, Vector2(-30.0, rect.position.y - 40.0), "!",
				HORIZONTAL_ALIGNMENT_CENTER, 60.0, 72, ARM)
	var font := ThemeDB.fallback_font
	draw_string(font, Vector2(rect.position.x, rect.position.y + size.y * 0.62), "DUMMY",
		HORIZONTAL_ALIGNMENT_CENTER, size.x, 26, OUTLINE if white else Color.WHITE)
