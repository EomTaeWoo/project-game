extends RefCounted
## 타격 한 번의 공통 처리(기본공격·스킬). Counter / Back Attack / 크리티컬 배율, 콤보, 각성 게이지.
## 맞았는지(범위·깊이) 판단은 호출하는 쪽이 하고, 범위 도우미만 여기에 둔다.

const Combat := preload("res://data/combat_data.gd")


## dir: 적이 밀려나는 방향. Back Attack은 플레이어가 적의 등 뒤에 있는지로 정한다.
static func strike(player: Node2D, enemy: Node2D, dir: int, attack: Dictionary) -> void:
	var tags: Array = []
	var mult := 1.0
	if enemy.is_attacking():
		tags.append("카운터")
		mult *= Combat.COUNTER_MULT
	if signf(player.position.x - enemy.position.x) == -float(enemy.facing):
		tags.append("백어택")
		mult *= Combat.BACK_ATTACK_MULT
	var crit := randf() < Combat.CRIT_CHANCE
	if crit:
		mult *= Combat.CRIT_MULT
	enemy.take_hit(int(round(attack.damage * mult)), dir, attack, crit, tags)
	player.skills.add_gauge(attack.gauge)
	var combo := player.get_tree().get_first_node_in_group("combo_counter")
	if combo:
		combo.register_hit()
	Sound.hit(attack.knockdown, combo.count if combo else 0)


## 바닥 타원(원형 광역) 안의 적을 한 번씩 때린다. 중심에서 바깥쪽으로 밀어낸다. 맞은 수를 돌려준다.
static func strike_area(player: Node2D, center: Vector2, radius: Vector2, attack: Dictionary) -> int:
	var count := 0
	for enemy in player.get_tree().get_nodes_in_group("enemies"):
		if not enemy.can_be_hit() or not in_ellipse(enemy, center, radius):
			continue
		var dx: float = enemy.position.x - center.x
		strike(player, enemy, int(signf(dx)) if dx != 0.0 else player.facing, attack)
		count += 1
	return count


static func in_ellipse(enemy: Node2D, center: Vector2, radius: Vector2) -> bool:
	var dx := maxf(0.0, absf(enemy.position.x - center.x) - enemy.half_width) / radius.x
	var dy := (enemy.position.y - center.y) / radius.y
	return dx * dx + dy * dy <= 1.0


## 발 위치가 바닥 타원 안인가(플레이어의 장판 판정: 그려진 테두리와 똑같이 본다).
static func inside(pos: Vector2, center: Vector2, radius: Vector2) -> bool:
	return ((pos - center) / radius).length_squared() <= 1.0


static func same_line(who: Node2D, y: float) -> bool:
	return absf(who.position.y - y) <= Combat.DEPTH_TOLERANCE
