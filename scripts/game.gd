extends Node
## 게임 흐름: 타이틀 → 한 판(main.tscn) → 게임오버 또는 보상 화면 → 다시 하기 / 타이틀. 일시정지 포함.
## 새 판은 항상 main.tscn을 통째로 새로 만들어 시작한다. 체력·쿨타임·콤보·몬스터·장판을 따로 되돌리는 코드는 없다.
## 판 밖에 남는 상태(배속, 일시정지, 누르고 있던 터치)는 각각 room_flow.gd, 여기, touch_controls.gd가 푼다.

const MainScene := preload("res://scenes/main.tscn")
const Difficulty := preload("res://data/difficulty_data.gd")
const Room := preload("res://scripts/room_config.gd")
const UiText := preload("res://scripts/ui_text.gd")
const FADE_TIME := 0.3

var run: Node2D            # 진행 중인 판. 타이틀에서는 null
var _debug_on := OS.is_debug_build()   # 배포판(release)은 꺼진 채 시작한다. 판이 바뀌어도 표시 여부를 이어 간다

@onready var run_root: Node = $Run
@onready var title_layer: CanvasLayer = $TitleBack
@onready var menu: Control = $Menu/MenuScreen
@onready var fade: ColorRect = $Menu/Fade


func _ready() -> void:
	menu.chosen.connect(func(id: String) -> void: _choose.call_deferred(id))   # 입력 처리가 끝난 뒤 판을 지운다
	show_title()


func show_title() -> void:
	_drop_run()
	Room.width = Room.VIEW_SIZE.x
	title_layer.visible = true
	$TitleBack/Sea.reveal()
	menu.open("title")
	Sound.music("garden")
	fade.color.a = 1.0


func start_run() -> void:
	_drop_run()
	title_layer.visible = false
	$TitleBack/Sea.reset()
	menu.close()
	run = MainScene.instantiate()
	run_root.add_child(run)
	run.debug_label.visible = _debug_on
	run.touch.visible = run.touch.visible or menu.touched
	run.touch.pause_pressed.connect(pause)
	run.touch.mute_pressed.connect(Sound.toggle_mute)
	run.rooms.ended.connect(_on_ended)
	fade.color.a = 1.0


func pause() -> void:
	if run == null or menu.kind != "" or run.rooms.is_over():
		return
	get_tree().paused = true   # 누르고 있던 터치는 touch_controls.gd가 이때 놓는다
	menu.open("pause")


func resume() -> void:
	get_tree().paused = false
	menu.close()


func _drop_run() -> void:
	get_tree().paused = false
	if run:
		_debug_on = run.debug_label.visible
		run.free()
		run = null


func _on_ended(outcome: String) -> void:
	run.touch.release_all()
	run.touch.visible = false
	if outcome == "gameover":
		menu.stats = "%s      방 %d/%d      시간 %s      최대 콤보 %d" % [Difficulty.level().name, run.rooms.index + 1, run.rooms.Data.ROOMS.size(),
			UiText.clock(run.rooms.elapsed), run.combo.best]
	menu.open(outcome)


func _choose(id: String) -> void:
	match id:
		"start", "restart":
			start_run()
		"resume":
			resume()
		"title":
			show_title()
		"difficulty":
			Difficulty.toggle()
		"mute":
			Sound.toggle_mute()


func _process(delta: float) -> void:
	fade.color.a = maxf(0.0, fade.color.a - delta / FADE_TIME)
	fade.visible = fade.color.a > 0.0


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		if menu.kind == "pause":
			resume()
		else:
			pause()
