extends RefCounted
## 난이도(단계 7). 몬스터·네임드·보스의 체력과 플레이어가 받는 피해에 곱하는 배율만 바꾼다.
## 장판 예고 시간과 패턴은 그대로 둔다(쉬움에서 익힌 회피가 보통에서도 통하게).
## 고른 난이도는 타이틀에서만 바뀌고, 다시 시작해도 이어진다.

const LEVELS := {
	"easy": {"name": "쉬움", "enemy_hp": 0.85, "damage": 0.6},
	"normal": {"name": "보통", "enemy_hp": 1.0, "damage": 1.0},
}

static var current := "normal"


static func level() -> Dictionary:
	return LEVELS[current]


static func toggle() -> void:
	current = "easy" if current == "normal" else "normal"
