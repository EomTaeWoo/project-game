extends RefCounted
## 소리 표. 이름 → 파일(여럿이면 번갈아 고름), 크기(dB), 같은 소리를 다시 낼 수 있는 간격(초), 높낮이 흔들림.
## 출처와 라이선스는 assets/audio/CREDITS.md에 기록한다.

const DIR := "res://assets/audio/"
const VOICES := 14              # 동시에 울리는 효과음 수 상한
const MUSIC_FADE := 0.8         # 배경음악이 바뀔 때 겹치는 시간
const COMBO_PITCH := 0.012      # 콤보가 이어질수록 타격음이 조금씩 높아진다(다단히트가 단조롭지 않게)
const COMBO_PITCH_MAX := 0.30

const MUSIC := {
	"garden": {"file": "bgm/garden.ogg", "db": -9.0},
	"boss": {"file": "bgm/boss.ogg", "db": -9.0},
}

const SFX := {
	"swing": {"files": ["sfx/swing_1.ogg", "sfx/swing_2.ogg", "sfx/swing_3.ogg"], "db": -11.0, "gap": 0.05, "vary": 0.08},
	"hit": {"files": ["sfx/hit_1.ogg", "sfx/hit_2.ogg", "sfx/hit_3.ogg"], "db": -7.0, "gap": 0.045, "vary": 0.05},
	"hit_heavy": {"files": ["sfx/hit_heavy.ogg"], "db": -4.0, "gap": 0.06, "vary": 0.05},
	"flame": {"files": ["sfx/flame.ogg"], "db": -6.0, "gap": 0.2, "vary": 0.03},
	"launch": {"files": ["sfx/launch.ogg"], "db": -5.0, "gap": 0.1, "vary": 0.04},
	"explosion": {"files": ["sfx/explosion_1.ogg", "sfx/explosion_2.ogg"], "db": -3.0, "gap": 0.08, "vary": 0.08},
	"shock": {"files": ["sfx/shock.ogg"], "db": -6.0, "gap": 0.1, "vary": 0.05},
	"crescent": {"files": ["sfx/crescent.ogg"], "db": -5.0, "gap": 0.1, "vary": 0.04},
	"charge": {"files": ["sfx/charge.ogg"], "db": -8.0, "gap": 0.2, "vary": 0.0},
	"awaken": {"files": ["sfx/awaken.ogg"], "db": -1.0, "gap": 0.2, "vary": 0.0},
	"hurt": {"files": ["sfx/hurt.ogg"], "db": -5.0, "gap": 0.1, "vary": 0.06},
	"orb": {"files": ["sfx/orb.ogg"], "db": -9.0, "gap": 0.06, "vary": 0.06},
	"slam": {"files": ["sfx/slam.ogg"], "db": -4.0, "gap": 0.08, "vary": 0.05},
	"tide": {"files": ["sfx/tide.ogg"], "db": -5.0, "gap": 0.08, "vary": 0.07},
	"dash": {"files": ["sfx/dash.ogg"], "db": -6.0, "gap": 0.1, "vary": 0.04},
	"portal": {"files": ["sfx/portal.ogg"], "db": -10.0, "gap": 0.15, "vary": 0.08},
	"roar": {"files": ["sfx/roar.ogg"], "db": -5.0, "gap": 0.3, "vary": 0.0},
	"go": {"files": ["sfx/go.ogg"], "db": -7.0, "gap": 0.2, "vary": 0.0},
	"ui_move": {"files": ["sfx/ui_move.ogg"], "db": -12.0, "gap": 0.04, "vary": 0.0},
	"ui_select": {"files": ["sfx/ui_select.ogg"], "db": -8.0, "gap": 0.05, "vary": 0.0},
	"clear": {"files": ["sfx/clear.ogg"], "db": -4.0, "gap": 0.5, "vary": 0.0},
	"gameover": {"files": ["sfx/gameover.ogg"], "db": -5.0, "gap": 0.5, "vary": 0.0},
}
