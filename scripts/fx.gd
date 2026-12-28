extends RefCounted
## 이펙트/데미지 숫자 생성 도우미. 레이어 규칙: 캐릭터 < 이펙트(z 10) < 데미지 숫자(z 20) < HUD.

const FloatingText := preload("res://scripts/floating_text.gd")
const HitSpark := preload("res://scripts/hit_spark.gd")

const CRIT_COLOR := Color("FFD60A")
const COUNTER_COLOR := Color("7FE7DC")
const BACK_COLOR := Color("FFC53D")


static func number(tree: SceneTree, pos: Vector2, value: int, crit: bool) -> void:
	var t := FloatingText.new()
	t.text = str(value)
	t.color = CRIT_COLOR if crit else Color.WHITE
	t.font_size = 72 if crit else 48
	t.pop = crit
	t.position = pos
	_add(tree, "damage_numbers", t)


static func callout(tree: SceneTree, pos: Vector2, text: String) -> void:
	var t := FloatingText.new()
	t.text = text
	t.color = COUNTER_COLOR if text == "Counter" else BACK_COLOR
	t.font_size = 40
	t.life = 0.8
	t.rise = 40.0
	t.pop = true
	t.position = pos
	_add(tree, "damage_numbers", t)


static func spark(tree: SceneTree, pos: Vector2, strong: bool) -> void:
	var s := HitSpark.new()
	s.radius = 70.0 if strong else 44.0
	s.position = pos
	_add(tree, "effects", s)


static func _add(tree: SceneTree, group: String, node: Node) -> void:
	var layer := tree.get_first_node_in_group(group)
	if layer:
		layer.add_child(node)
	else:
		node.free()
