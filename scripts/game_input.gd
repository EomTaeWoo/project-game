extends Node
## 입력 액션을 한 곳에서 등록한다(오토로드).
## 키 배치는 docs/02-development-plan.md 입력 항목 기준. 점프·대시는 도입 단계에서 추가한다.

const BINDINGS := {
	"move_left": [KEY_LEFT, KEY_A],
	"move_right": [KEY_RIGHT, KEY_D],
	"move_up": [KEY_UP, KEY_W],
	"move_down": [KEY_DOWN, KEY_S],
	"attack": [KEY_Z, KEY_J],
	"skill_1": [KEY_1, KEY_KP_1],
	"skill_2": [KEY_2, KEY_KP_2],
	"skill_3": [KEY_3, KEY_KP_3],
	"skill_4": [KEY_4, KEY_KP_4],
	"awakening": [KEY_R],
	"pause": [KEY_ESCAPE, KEY_P],
	"mute": [KEY_M],
	"toggle_debug": [KEY_F3],
}


func _ready() -> void:
	for action: String in BINDINGS:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		for keycode: Key in BINDINGS[action]:
			var event := InputEventKey.new()
			event.physical_keycode = keycode
			InputMap.action_add_event(action, event)
