extends Control
## 우상단 콤보 카운터. 2초 동안 못 때리면 초기화, 타격 시 1.2배로 커졌다 돌아온다.

const Combat := preload("res://data/combat_data.gd")

var count := 0
var best := 0          # 이번 판의 최대 콤보
var _idle := 0.0
var _pop := 0.0

@onready var number: Label = $Number
@onready var caption: Label = $Caption


func _ready() -> void:
	add_to_group("combo_counter")
	visible = false
	pivot_offset = Vector2(size.x, size.y * 0.5)


func register_hit() -> void:
	count += 1
	best = maxi(best, count)
	_idle = 0.0
	_pop = 0.12
	number.text = str(count)
	var hot := count >= 50
	number.add_theme_color_override("font_color", Color("FFD60A") if hot else Color.WHITE)
	visible = count >= 2


func _process(delta: float) -> void:
	if count == 0:
		return
	_idle += delta
	if _idle >= Combat.COMBO_RESET:
		count = 0
		visible = false
		scale = Vector2.ONE
		return
	_pop = maxf(0.0, _pop - delta)
	scale = Vector2.ONE * (1.0 + 0.2 * (_pop / 0.12))
