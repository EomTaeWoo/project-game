extends Node
## 소리(autoload `Sound`): 효과음 play("이름"), 배경음악 music("이름"), 음소거. 표는 data/sound_data.gd.
## 판(main.tscn)이 새로 만들어져도 음악과 음소거 상태가 이어지고, 일시정지 중에도 메뉴 소리가 난다.

const Data := preload("res://data/sound_data.gd")

const SILENT := -50.0

var muted := false:
	set(value):
		muted = value
		AudioServer.set_bus_mute(0, muted)
var track := ""              # 지금 흐르는 배경음악("" = 없음)
var counts := {}             # 이름 → 낸 횟수(테스트가 본다)

var _streams := {}
var _voices: Array[AudioStreamPlayer] = []
var _next := 0
var _clock := 0.0            # 실제로 흐른 시간(느린 화면의 영향을 받지 않는다)
var _last := {}              # 이름 → 마지막으로 낸 시각(_clock)
var _players := {}           # 배경음악 이름 → 재생기
var _goals := {}             # 배경음악 이름 → 향해 가는 크기(dB)
var _rng := RandomNumberGenerator.new()   # 전투의 난수 순서를 건드리지 않게 따로 쓴다


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for id: String in Data.SFX:
		_streams[id] = Data.SFX[id].files.map(func(f: String) -> AudioStream: return load(Data.DIR + f))
	for i in Data.VOICES:
		var voice := AudioStreamPlayer.new()
		add_child(voice)
		_voices.append(voice)
	for id: String in Data.MUSIC:
		var stream: AudioStreamOggVorbis = load(Data.DIR + Data.MUSIC[id].file)
		stream.loop = true
		var p := AudioStreamPlayer.new()
		p.stream = stream
		add_child(p)
		_players[id] = p


## 배경음악 크기를 목표까지 서서히 옮긴다. 보스 처치 느린 화면에 끌려가지 않게 실제 시간으로 센다.
func _process(delta: float) -> void:
	delta /= Engine.time_scale
	_clock += delta
	var step := -SILENT * delta / Data.MUSIC_FADE
	for id: String in _goals.keys():
		var p: AudioStreamPlayer = _players[id]
		p.volume_db = move_toward(p.volume_db, _goals[id], step)
		if p.volume_db == _goals[id]:
			_goals.erase(id)
			if p.volume_db <= SILENT:
				p.stop()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("mute"):
		toggle_mute()


func toggle_mute() -> void:
	muted = not muted


## 효과음 하나. 같은 소리가 너무 촘촘하면(gap) 건너뛴다. 재생기가 모두 차면 가장 오래된 것부터 끊는다.
func play(id: String, pitch := 1.0) -> void:
	var s: Dictionary = Data.SFX[id]
	if _clock - _last.get(id, -10.0) < s.gap:
		return
	_last[id] = _clock
	counts[id] = counts.get(id, 0) + 1
	var voice := _voices[_next]
	_next = (_next + 1) % _voices.size()
	voice.stream = _streams[id][_rng.randi() % _streams[id].size()]
	voice.volume_db = s.db
	voice.pitch_scale = pitch * (1.0 + _rng.randf_range(-s.vary, s.vary))
	voice.play()


## 특정 효과음을 멈춘다(맞아서 끊긴 화염 방사 등).
func stop(id: String) -> void:
	for voice in _voices:
		if voice.playing and voice.stream in _streams[id]:
			voice.stop()


## 타격음. 콤보가 이어지면 조금씩 높아진다.
func hit(heavy: bool, combo: int) -> void:
	play("hit_heavy" if heavy else "hit", 1.0 + minf(Data.COMBO_PITCH_MAX, combo * Data.COMBO_PITCH))


## 배경음악을 바꾼다. 이미 흐르는 곡이면 그대로 두고, ""이면 서서히 끈다.
func music(id: String) -> void:
	if id == track:
		return
	if track != "":
		_goals[track] = SILENT
	track = id
	if id != "":
		var p: AudioStreamPlayer = _players[id]
		if not p.playing:
			p.volume_db = SILENT
			p.play()
		_goals[id] = Data.MUSIC[id].db


func _exit_tree() -> void:
	for p in _voices + _players.values():
		p.stop()
