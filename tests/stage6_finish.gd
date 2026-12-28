extends Node
## 단계 6(이슈 #13) 마감: 배경 3레이어 속도, 한글 표시, 소리·배경음악 전환·음소거, 물그림자 초기화. 실패가 있으면 종료 코드 1.
## 실루엣 구분은 그림이 필요해 stage6_screenshots.gd가 잰다.
const Room := preload("res://scripts/room_config.gd")
const Rig := preload("res://scripts/rig.gd")
const UiText := preload("res://scripts/ui_text.gd")
const SoundData := preload("res://data/sound_data.gd")
const Combat := preload("res://data/combat_data.gd")

var fails := 0
var game


func check(name: String, ok: bool, detail := "") -> void:
	if not ok: fails += 1
	print("PASS " if ok else "FAIL ", name, "  ", detail)


func frames(n: int) -> void:
	for i in n: await get_tree().physics_frame


func key(code: Key) -> void:
	for down in [true, false]:
		var e := InputEventKey.new()
		e.keycode = code; e.physical_keycode = code; e.pressed = down
		Input.parse_input_event(e)
		await frames(2)


func tap(pos: Vector2) -> void:
	for down in [true, false]:
		var e := InputEventScreenTouch.new()
		e.index = 0; e.position = get_viewport().get_final_transform() * pos; e.pressed = down
		Input.parse_input_event(e)
		await frames(2)


func playing() -> Array:
	return Sound._players.keys().filter(func(k): return Sound._players[k].playing)


func _ready() -> void:
	seed(6)
	texts()
	game = load("res://scenes/game.tscn").instantiate(); add_child(game)
	await frames(60)
	check("타이틀 음악", Sound.track == "garden" and playing() == ["garden"])
	menu_korean("title")
	await key(KEY_ENTER)
	await parallax()
	await skills()
	await mute()
	await boss()
	print("RESULT ", "ALL PASS" if fails == 0 else "%d FAILED" % fails)
	get_tree().quit(1 if fails else 0)


## 화면에 보이는 레이어 위치가 카메라 이동의 0.2 / 0.5 / 1.0배로 움직이는가
func parallax() -> void:
	var m = game.run
	m.rooms.load_room(2); m.rooms.phase = "off"
	var layers: Dictionary = m.get_node("Background").layers
	var seen := []
	for x in [200.0, 1500.0, 3200.0]:
		m.player.position.x = x
		await frames(150)
		var at := {"cam": m.camera.get_screen_center_position().x}
		for id in layers: at[id] = layers[id].get_global_transform_with_canvas().origin.x
		seen.append(at)
	for i in 2:
		var moved: float = seen[i + 1].cam - seen[i].cam
		var got := {}
		for id in layers: got[id] = snappedf((seen[i].get(id) - seen[i + 1].get(id)) / moved, 0.001)
		check("카메라 %.0fpx 이동: 원경 0.2 / 중경 0.5 / 근경 1.0" % moved, moved > 300.0
			and got == {"far": 0.2, "mid": 0.5, "near": 1.0}, str(got))
	for w in [1920.0, 2400.0, 3360.0, 3840.0]:   # 원경 그림이 화면 끝까지 덮는가
		var left: float = w - 1920.0
		var right: float = -40.0 + preload("res://assets/sprites/bg_far.svg").get_width() + left * 0.8
		if right < w + 16.0: check("원경이 방 폭 %.0f를 덮음" % w, false, "%.0f" % right)


func has_hangul(s: String) -> bool:
	for c in s:
		if c.unicode_at(0) >= 0xAC00 and c.unicode_at(0) <= 0xD7A3: return true
	return false


## 코드에 있는 모든 한글이 두 글꼴에 들어 있는가(빠진 글자는 네모로 보인다)
func texts() -> void:
	var title: Font = ThemeDB.fallback_font
	check("기본 글꼴 Galmuri11, 본문 Pretendard", title.get_font_name().begins_with("Galmuri11") and UiText.BODY.get_font_name().begins_with("Pretendard"),
		"%s / %s" % [title.get_font_name(), UiText.BODY.get_font_name()])
	var missing := {}; var count := 0
	var quoted := RegEx.create_from_string("\"([^\"\\n]*)\"")
	for dir in ["res://scripts", "res://data"]:
		for f in DirAccess.get_files_at(dir):
			if not f.ends_with(".gd"): continue
			for hit in quoted.search_all(FileAccess.get_file_as_string(dir + "/" + f)):
				if not has_hangul(hit.get_string(1)): continue
				count += 1
				for c in hit.get_string(1):
					if not title.has_char(c.unicode_at(0)) or not UiText.BODY.has_char(c.unicode_at(0)): missing[c] = f
	check("화면 문구의 글자가 글꼴에 모두 있음", count > 30 and missing.is_empty(), "%d개 문구 %s" % [count, missing])


func menu_korean(kind: String) -> void:
	var bad = game.menu.items.filter(func(i): return i.id != "mute" and not has_hangul(i.text)).map(func(i): return i.text)
	check("메뉴 한글: %s" % kind, game.menu.kind == kind and bad.is_empty(), str(game.menu.items.map(func(i): return i.text)))


## 기본공격·스킬마다 정해진 소리가 나는가
func skills() -> void:
	var m = game.run; var p = m.player
	var hud: Dictionary = m.get_node("HUD/Status").shown
	check("HUD 한글", has_hangul(hud.room_text) and p.skills.Data.SKILLS.all(func(s): return has_hangul(s.name)), hud.room_text)
	p.position = Vector2(1000, 780)
	m.rooms._spawn("heavy", "portal", Vector2.ZERO)
	var foe = get_tree().get_nodes_in_group("monsters").back()
	foe.position = Vector2(1130, 780); foe.max_hp = 99999; foe.hp = 99999; foe._to_idle(); foe.invuln = 0.0; foe.cooldown = 999.0
	Sound.counts.clear()
	Input.action_press("attack"); await frames(50); Input.action_release("attack"); await frames(30)
	check("기본공격 소리", Sound.counts.get("swing", 0) >= 3 and Sound.counts.get("hit", 0) >= 2 and Sound.counts.get("hit_heavy", 0) >= 1, str(Sound.counts))
	for row in [[KEY_1, "flame"], [KEY_2, "launch"], [KEY_3, "shock"], [KEY_4, "crescent"], [KEY_R, "charge"]]:
		while p.state != "free": await frames(1)
		p.skills.mp = 100.0; p.skills.gauge = 100.0; Sound.counts.clear()
		await key(row[0]); await frames(130)
		var need: Array = {"launch": ["launch", "explosion"], "charge": ["charge", "awaken", "explosion"]}.get(row[1], [row[1]])
		check("스킬 소리: %s" % row[1], need.all(func(n): return Sound.counts.get(n, 0) > 0), str(Sound.counts))
	foe.hp = 1; p.invuln = 0.0; p.state = "free"
	p.take_hit(-1, preload("res://data/monster_data.gd").KINDS.melee.attack)
	check("맞는 소리", Sound.counts.get("hurt", 0) == 1)
	foe.free()
	var lost := []
	for id in SoundData.SFX: for f in SoundData.SFX[id].files: if not ResourceLoader.exists(SoundData.DIR + f): lost.append(f)
	check("소리 파일이 모두 있음", lost.is_empty(), "%d종 %s" % [SoundData.SFX.size(), lost])


func mute() -> void:
	var silent := func() -> bool: return AudioServer.is_bus_mute(0) and Sound.muted
	await key(KEY_M)
	check("M 키로 음소거", silent.call())
	await key(KEY_M)
	check("M 키로 다시 켜기", not AudioServer.is_bus_mute(0) and not Sound.muted)
	await tap(game.run.touch.MUTE_CENTER)
	check("터치 버튼으로 음소거", silent.call() and game.menu.kind == "" and not get_tree().paused)
	await key(KEY_ESCAPE)
	menu_korean("pause")
	for item in game.menu.items: if item.id == "mute": await tap(item.rect.get_center())
	check("일시정지 메뉴에서 다시 켜기(메뉴는 그대로)", not Sound.muted and game.menu.kind == "pause")
	Sound.muted = true
	for item in game.menu.items: if item.id == "restart": await tap(item.rect.get_center())
	check("다시 시작해도 음소거 유지", silent.call() and game.menu.kind == "")
	Sound.muted = false


func boss() -> void:
	var m = game.run
	m.rooms.load_room(3); m.rooms.phase = "entering"
	while m.rooms.phase != "intro": await frames(1)
	check("보스방: 배경음악이 보스 곡으로", Sound.track == "boss" and "boss" in playing())
	while m.rooms.phase != "fight": await frames(1)
	check("앞 곡은 서서히 꺼짐", playing() == ["boss"], str(playing()))
	var b = m.rooms._boss
	b.hp = 1401
	b.take_hit(5, 1, Combat.COMBO[0], false, [])
	while b.state != "idle": await frames(1)
	check("2단계: 물그림자 켜짐, 보스 곡 유지", Rig.reflection == 1.0 and Sound.track == "boss")
	b.hp = 1
	b.take_hit(5, 1, Combat.COMBO[2], false, [])
	while m.rooms.phase != "clear": await frames(1)
	check("처치: 보스 곡이 꺼지고 클리어 소리", Sound.track == "" and playing().is_empty() and Sound.counts.get("clear", 0) == 1, str(playing()))
	while game.menu.kind != "result" or not game.menu.active(): await frames(1)
	menu_korean("result")
	check("보상 화면: 정원 곡으로", Sound.track == "garden")
	await key(KEY_ENTER)
	await frames(3)
	check("새 판: 물그림자 꺼짐", Rig.reflection == 0.0 and Sound.track == "garden")
	m = game.run
	m.player.hp = 1; m.player.invuln = 0.0
	m.player.take_hit(-1, preload("res://data/monster_data.gd").KINDS.melee.attack)
	while game.menu.kind != "gameover": await frames(1)
	check("게임오버: 음악 꺼짐과 소리", Sound.track == "" and Sound.counts.get("gameover", 0) == 1)
	menu_korean("gameover")
