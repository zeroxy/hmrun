extends Node2D

const StageData = preload("res://scripts/stage_data.gd")
const SaveManager = preload("res://scripts/save_manager.gd")
const Runner = preload("res://scripts/runner.gd")
const AudioMan = preload("res://scripts/audio.gd")

var save
var audio
var runner
var ui: CanvasLayer
var screen: Control
var font: Font
var current_stage := 0
var intro_token := 0
var hud_labels := {}
var progress_bar: ProgressBar
var boss_label: Label
var paused := false
var autoplay := false
var current_screen := "intro"
var settings_back: Callable
var confirm_open := false
var confirm_dim: ColorRect
var confirm_cancel := Callable()
var last_back_msec := 0
var select_first := 0
var drag_start_x := -1.0

func _ready() -> void:
	get_tree().quit_on_go_back = false
	get_tree().set_auto_accept_quit(false)
	save = SaveManager.new()
	save.load_data()
	audio = AudioMan.new()
	add_child(audio)
	audio.set_enabled(bool(save.data["sound"]))
	runner = Runner.new()
	add_child(runner)
	runner.hud_changed.connect(_on_hud_changed)
	runner.finished.connect(_on_stage_finished)
	runner.failed.connect(_on_stage_failed)
	ui = CanvasLayer.new()
	add_child(ui)
	if ResourceLoader.exists("res://assets/font_kr.ttf"):
		font = load("res://assets/font_kr.ttf")
	var args := OS.get_cmdline_user_args()
	autoplay = args.has("--autoplay")
	var screenshot := ""
	var shot_kind := "title"
	for a in args:
		if a.begins_with("--screenshot-title="):
			screenshot = a.trim_prefix("--screenshot-title="); shot_kind = "title"
		elif a.begins_with("--screenshot-select="):
			screenshot = a.trim_prefix("--screenshot-select="); shot_kind = "select"
		elif a.begins_with("--screenshot-game="):
			screenshot = a.trim_prefix("--screenshot-game="); shot_kind = "game"
		elif a.begins_with("--stage="):
			current_stage = clampi(int(a.trim_prefix("--stage=")) - 1, 0, 9)
	if autoplay:
		_start_game(current_stage)
		runner.autoplay = true
		if args.has("--boss-test"):
			runner.world_x = runner.length - 900.0
		var seconds := 16.0
		for a in args:
			if a.begins_with("--autoplay-seconds="):
				seconds = float(a.trim_prefix("--autoplay-seconds="))
		await get_tree().create_timer(seconds).timeout
		print("AUTOPLAY_OK stage=", current_stage + 1, " hearts=", runner.hearts, " jelly=", runner.jelly_count, " world=", int(runner.world_x))
		get_tree().quit()
		return
	if screenshot != "":
		if shot_kind == "title":
			_show_title()
		elif shot_kind == "select":
			_show_stage_select()
		else:
			_start_game(current_stage)
			runner.autoplay = true
			if args.has("--boss-test"):
				runner.world_x = runner.length - 900.0
			if args.has("--punch-test"):
				runner.world_x = 2780.0
		if args.has("--intro-test"):
			_show_intro()
		if args.has("--back-test"):
			_notification(NOTIFICATION_WM_GO_BACK_REQUEST)
			var back_event := InputEventKey.new()
			back_event.pressed = true
			back_event.keycode = KEY_BACK
			_input(back_event)
		var shot_seconds := 0.34 if args.has("--punch-test") else 1.2
		for a in args:
			if a.begins_with("--shot-seconds="):
				shot_seconds = float(a.trim_prefix("--shot-seconds="))
		await get_tree().create_timer(shot_seconds).timeout
		var img := get_viewport().get_texture().get_image()
		img.save_png(screenshot)
		print("SCREENSHOT_SAVED ", screenshot)
		get_tree().quit()
		return
	_show_intro()

func _clear_screen() -> void:
	intro_token += 1
	if screen:
		screen.queue_free()
	screen = Control.new()
	screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(screen)
	paused = false

func _label(text: String, size: int, color := Color.WHITE, align := HORIZONTAL_ALIGNMENT_CENTER) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = align
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_shadow_color", Color(0.25, 0.12, 0.08, 0.55))
	l.add_theme_constant_override("shadow_offset_x", 3)
	l.add_theme_constant_override("shadow_offset_y", 3)
	if font:
		l.add_theme_font_override("font", font)
	return l

func _button(text: String, bg: Color, font_size := 36) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(250, 84)
	b.add_theme_font_size_override("font_size", font_size)
	b.add_theme_color_override("font_color", Color.WHITE)
	b.add_theme_color_override("font_hover_color", Color.WHITE)
	b.add_theme_color_override("font_pressed_color", Color.WHITE)
	if font:
		b.add_theme_font_override("font", font)
	for state in ["normal", "hover", "pressed", "disabled"]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = bg if state != "disabled" else Color(0.55, 0.55, 0.58, 0.85)
		if state == "hover": sb.bg_color = bg.lightened(0.12)
		if state == "pressed": sb.bg_color = bg.darkened(0.12)
		sb.corner_radius_top_left = 42; sb.corner_radius_top_right = 42
		sb.corner_radius_bottom_left = 42; sb.corner_radius_bottom_right = 42
		sb.border_width_left = 5; sb.border_width_right = 5
		sb.border_width_top = 5; sb.border_width_bottom = 5
		sb.border_color = Color.WHITE
		sb.shadow_color = Color(0.3, 0.15, 0.1, 0.35)
		sb.shadow_size = 8
		sb.shadow_offset = Vector2(0, 4)
		b.add_theme_stylebox_override(state, sb)
	b.pressed.connect(func(): audio.play("button"))
	return b

func _full_texture(path: String) -> TextureRect:
	var tr := TextureRect.new()
	tr.texture = load(path)
	tr.set_anchors_preset(Control.PRESET_FULL_RECT)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return tr

func _ui_path(file_name: String) -> String:
	var custom_path := "res://assets/ui/custom/" + file_name
	return custom_path if ResourceLoader.exists(custom_path) else "res://assets/ui/" + file_name

func _intro_panel(path: String, index: int) -> TextureRect:
	var tr := TextureRect.new()
	tr.texture = load(path)
	# Intro panels are 512x1152; four 320x720 panels fill the 1280x720
	# landscape frame exactly, so every panel shows full-shot with no crop
	# on unfolded and folded (letterboxed) screens alike.
	tr.position = Vector2(index * 320, 0)
	tr.size = Vector2(320, 720)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return tr

func _show_intro() -> void:
	current_screen = "intro"
	_clear_screen()
	runner.stop()
	runner.visible = false
	var token := intro_token
	var captions := ["현명이가 달려와요!", "초코대왕이 길을 막았어요!", "정권치기!", "뿅! 하늘로 날아갔어요!"]
	var panels: Array = []
	for i in 4:
		var panel := _intro_panel(_ui_path("intro%d.jpg" % (i + 1)), i)
		panel.modulate = Color(0.16, 0.16, 0.24, 1.0)
		screen.add_child(panel)
		panel.position = Vector2(i * 320, 0)
		panel.size = Vector2(320, 720)
		panels.append(panel)
	var cap_bg := PanelContainer.new()
	cap_bg.position = Vector2(290, 624); cap_bg.size = Vector2(700, 78)
	var cap_sb := StyleBoxFlat.new()
	cap_sb.bg_color = Color(0.16, 0.08, 0.22, 0.72)
	cap_sb.corner_radius_top_left = 39; cap_sb.corner_radius_top_right = 39
	cap_sb.corner_radius_bottom_left = 39; cap_sb.corner_radius_bottom_right = 39
	cap_bg.add_theme_stylebox_override("panel", cap_sb)
	cap_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	screen.add_child(cap_bg)
	var cap := _label("", 46)
	cap.set_anchors_preset(Control.PRESET_FULL_RECT)
	cap.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	cap_bg.add_child(cap)
	var skip := _button("건너뛰기", Color(0.45, 0.35, 0.75, 0.92), 28)
	skip.custom_minimum_size = Vector2(190, 64)
	skip.position = Vector2(1062, 24); skip.size = Vector2(190, 64)
	skip.pressed.connect(_show_title)
	screen.add_child(skip)
	for i in 4:
		if token != intro_token:
			return
		for j in 4:
			if j < i:
				panels[j].modulate = Color(0.62, 0.62, 0.72, 1.0)
			elif j == i:
				panels[j].modulate = Color.WHITE
		cap.text = captions[i]
		if i == 2:
			audio.play("punch")
		if i == 3:
			audio.play("pop")
		await get_tree().create_timer([1.15, 0.95, 0.85, 1.25][i]).timeout
	if token == intro_token:
		_show_title()

func _show_title() -> void:
	current_screen = "title"
	_clear_screen()
	runner.stop()
	runner.visible = false
	screen.add_child(_full_texture(_ui_path("title_bg.jpg")))
	var logo := TextureRect.new()
	logo.texture = load("res://assets/ui/title_logo.png")
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.position = Vector2(465, 18); logo.size = Vector2(700, 290)
	logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	screen.add_child(logo)
	var pop := _label("뿅!", 72, Color(1, 0.3, 0.58))
	pop.position = Vector2(1110, 150); pop.size = Vector2(150, 100); pop.rotation = deg_to_rad(-8)
	screen.add_child(pop)
	var intro_btn := _button("인트로 다시 보기", Color(0.62, 0.42, 0.92, 0.95), 29)
	intro_btn.custom_minimum_size = Vector2(255, 68)
	intro_btn.position = Vector2(28, 28); intro_btn.size = Vector2(255, 68)
	intro_btn.pressed.connect(_show_intro)
	screen.add_child(intro_btn)
	var start := _button("▶ 시작하기", Color(0.32, 0.80, 0.59), 40)
	start.position = Vector2(690, 565); start.size = Vector2(300, 92)
	start.pressed.connect(_show_stage_select)
	screen.add_child(start)
	var settings := _button("설정", Color(1.0, 0.62, 0.78), 36)
	settings.position = Vector2(1015, 565); settings.size = Vector2(190, 92)
	settings.pressed.connect(func(): _show_settings(_show_title))
	screen.add_child(settings)
	var ver := _label("v0.1.9", 24, Color(1, 1, 1, 0.85), HORIZONTAL_ALIGNMENT_RIGHT)
	ver.position = Vector2(1120, 675); ver.size = Vector2(120, 36)
	screen.add_child(ver)
	audio.start_bgm()

func _show_settings(back: Callable) -> void:
	current_screen = "settings"
	settings_back = back
	_clear_screen()
	screen.add_child(_full_texture(_ui_path("title_bg.jpg")))
	var dim := ColorRect.new()
	dim.color = Color(0.18, 0.10, 0.28, 0.62)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	screen.add_child(dim)
	var panel := PanelContainer.new()
	panel.position = Vector2(340, 105); panel.size = Vector2(600, 510)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(1, 0.97, 0.92, 0.97)
	sb.corner_radius_top_left = 36; sb.corner_radius_top_right = 36
	sb.corner_radius_bottom_left = 36; sb.corner_radius_bottom_right = 36
	sb.border_width_left = 6; sb.border_width_right = 6; sb.border_width_top = 6; sb.border_width_bottom = 6
	sb.border_color = Color(1, 0.55, 0.72)
	panel.add_theme_stylebox_override("panel", sb)
	screen.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 22)
	panel.add_child(box)
	var title := _label("설정", 52, Color(0.36, 0.20, 0.13))
	box.add_child(title)
	var swap_text := "버튼 위치: 왼쪽 점프 · 오른쪽 정권" if save.data["swap_buttons"] else "버튼 위치: 왼쪽 정권 · 오른쪽 점프"
	var swap := _button(swap_text, Color(0.45, 0.65, 0.95), 30)
	swap.custom_minimum_size = Vector2(520, 78)
	swap.pressed.connect(func():
		save.data["swap_buttons"] = not bool(save.data["swap_buttons"])
		save.save_data()
		_show_settings(back))
	box.add_child(swap)
	var sound := _button("소리: 켜짐" if save.data["sound"] else "소리: 꺼짐", Color(0.55, 0.78, 0.45), 32)
	sound.custom_minimum_size = Vector2(520, 78)
	sound.pressed.connect(func():
		save.data["sound"] = not bool(save.data["sound"])
		save.save_data()
		audio.set_enabled(bool(save.data["sound"]))
		_show_settings(back))
	box.add_child(sound)
	var intro := _button("인트로 다시 보기", Color(0.72, 0.52, 0.92), 32)
	intro.custom_minimum_size = Vector2(520, 78)
	intro.pressed.connect(_show_intro)
	box.add_child(intro)
	var close := _button("닫기", Color(1, 0.45, 0.62), 34)
	close.custom_minimum_size = Vector2(520, 78)
	close.pressed.connect(back)
	box.add_child(close)

func _show_stage_select() -> void:
	current_screen = "select"
	_clear_screen()
	runner.stop()
	runner.visible = false
	screen.add_child(_full_texture(_ui_path("title_bg.jpg")))
	var dim := ColorRect.new()
	dim.color = Color(0.16, 0.22, 0.42, 0.26)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	screen.add_child(dim)
	var title := _label("현명이와 스테이지 선택", 54)
	title.position = Vector2(340, 18); title.size = Vector2(600, 74)
	screen.add_child(title)
	if ResourceLoader.exists("res://assets/characters/custom/celebrate.png"):
		var hero := TextureRect.new()
		hero.texture = load("res://assets/characters/custom/celebrate.png")
		hero.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		hero.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		hero.position = Vector2(238, 2); hero.size = Vector2(96, 104)
		hero.mouse_filter = Control.MOUSE_FILTER_IGNORE
		screen.add_child(hero)
	var back := _button("← 타이틀", Color(0.45, 0.35, 0.75, 0.94), 28)
	back.custom_minimum_size = Vector2(180, 62); back.position = Vector2(28, 24)
	back.pressed.connect(_show_title)
	screen.add_child(back)
	var settings := _button("설정", Color(1, 0.55, 0.72, 0.94), 28)
	settings.custom_minimum_size = Vector2(150, 62); settings.position = Vector2(1100, 24)
	settings.pressed.connect(func(): _show_settings(_show_stage_select))
	screen.add_child(settings)
	# Carousel: three big cards per screen, swipe or arrows to move.
	var first := clampi(select_first, 0, 7)
	select_first = first
	for slot in 3:
		var i := first + slot
		var x := 90.0 + slot * 390.0
		var y := 130.0
		var unlocked := i + 1 <= int(save.data["unlocked_stage"])
		var card := _button("", Color(1, 0.97, 0.92, 0.97) if unlocked else Color(0.72, 0.70, 0.76, 0.95), 24)
		card.custom_minimum_size = Vector2(360, 470)
		card.position = Vector2(x, y); card.size = Vector2(360, 470)
		var idx := i
		card.pressed.connect(func(): _confirm_stage(idx))
		screen.add_child(card)
		var thumb := TextureRect.new()
		thumb.texture = load(StageData.STAGES[i]["bg"])
		thumb.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		thumb.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		thumb.position = Vector2(x + 14, y + 14); thumb.size = Vector2(332, 210)
		thumb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if not unlocked:
			thumb.modulate = Color(0.55, 0.55, 0.62)
		screen.add_child(thumb)
		if unlocked and ResourceLoader.exists("res://assets/characters/custom/run.png"):
			var mini := TextureRect.new()
			mini.texture = load("res://assets/characters/custom/run.png")
			mini.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			mini.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			mini.position = Vector2(x + 258, y + 128); mini.size = Vector2(96, 96)
			mini.mouse_filter = Control.MOUSE_FILTER_IGNORE
			screen.add_child(mini)
		var stars := int(save.data["stars"].get(str(i), 0))
		var name_label := _label("%d. %s" % [i + 1, StageData.STAGES[i]["name"]], 40, Color(0.36, 0.20, 0.13))
		name_label.position = Vector2(x + 10, y + 238); name_label.size = Vector2(340, 58)
		name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		screen.add_child(name_label)
		var desc := _label(StageData.STAGES[i]["desc"] if unlocked else "앞 스테이지를 깨면 열려요", 27, Color(0.45, 0.38, 0.42))
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc.position = Vector2(x + 16, y + 304); desc.size = Vector2(328, 76)
		desc.mouse_filter = Control.MOUSE_FILTER_IGNORE
		screen.add_child(desc)
		var star_label := _label("★".repeat(stars) + "☆".repeat(3 - stars), 44, Color(1, 0.72, 0.18))
		star_label.position = Vector2(x + 10, y + 392); star_label.size = Vector2(340, 60)
		star_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		screen.add_child(star_label)
	var prev := _button("◀", Color(0.45, 0.35, 0.75, 0.94), 40)
	prev.custom_minimum_size = Vector2(76, 110)
	prev.position = Vector2(4, 310); prev.size = Vector2(76, 110)
	prev.disabled = first <= 0
	prev.pressed.connect(func():
		select_first = maxi(0, select_first - 3)
		_show_stage_select())
	screen.add_child(prev)
	var next := _button("▶", Color(0.45, 0.35, 0.75, 0.94), 40)
	next.custom_minimum_size = Vector2(76, 110)
	next.position = Vector2(1200, 310); next.size = Vector2(76, 110)
	next.disabled = first >= 7
	next.pressed.connect(func():
		select_first = mini(7, select_first + 3)
		_show_stage_select())
	screen.add_child(next)
	var page := first / 3
	var dots := ""
	for d in 4:
		dots += "●" if d == page else "○"
	var dot_label := _label(dots, 30, Color.WHITE)
	dot_label.position = Vector2(540, 622); dot_label.size = Vector2(200, 44)
	dot_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	screen.add_child(dot_label)
	var hint := _label("좌우로 밀어서 넘겨요", 24, Color(1, 1, 1, 0.9))
	hint.position = Vector2(490, 662); hint.size = Vector2(300, 36)
	hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	screen.add_child(hint)

func _confirm_stage(idx: int) -> void:
	if idx + 1 > int(save.data["unlocked_stage"]):
		_show_confirm("앞 스테이지를 먼저 깨야 열려요", "알겠어요", func(): pass)
		return
	_show_confirm("%d. %s\n이 스테이지를 시작할까요?" % [idx + 1, StageData.STAGES[idx]["name"]], "시작!", func(): _start_game(idx))

func _start_game(index: int) -> void:
	current_screen = "game"
	current_stage = index
	_clear_screen()
	runner.visible = true
	runner.scale = Vector2.ONE * 1.23
	runner.position = Vector2(-114, -108)
	runner.start_stage(index, StageData.STAGES[index], audio)
	_build_hud()
	audio.start_bgm()

func _build_hud() -> void:
	hud_labels.clear()
	var top := ColorRect.new()
	top.color = Color(0.20, 0.12, 0.30, 0.38)
	top.position = Vector2(0, 0); top.size = Vector2(1280, 76)
	screen.add_child(top)
	var stage_label := _label("%d. %s" % [current_stage + 1, StageData.STAGES[current_stage]["name"]], 30, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT)
	stage_label.position = Vector2(24, 16); stage_label.size = Vector2(330, 46)
	screen.add_child(stage_label)
	hud_labels["hearts"] = _label("♥♥♥♥", 38, Color(1, 0.42, 0.58), HORIZONTAL_ALIGNMENT_LEFT)
	hud_labels["hearts"].position = Vector2(360, 12); hud_labels["hearts"].size = Vector2(230, 50)
	screen.add_child(hud_labels["hearts"])
	hud_labels["jelly"] = _label("젤리 0", 30, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT)
	hud_labels["jelly"].position = Vector2(600, 17); hud_labels["jelly"].size = Vector2(210, 46)
	screen.add_child(hud_labels["jelly"])
	hud_labels["score"] = _label("점수 0", 30, Color.WHITE, HORIZONTAL_ALIGNMENT_RIGHT)
	hud_labels["score"].position = Vector2(820, 17); hud_labels["score"].size = Vector2(250, 46)
	screen.add_child(hud_labels["score"])
	var pause := _button("Ⅱ", Color(1, 0.55, 0.72, 0.95), 30)
	pause.custom_minimum_size = Vector2(68, 58); pause.position = Vector2(1184, 9); pause.size = Vector2(68, 58)
	pause.pressed.connect(_show_pause)
	screen.add_child(pause)
	progress_bar = ProgressBar.new()
	progress_bar.min_value = 0; progress_bar.max_value = 100; progress_bar.value = 0
	progress_bar.show_percentage = false
	progress_bar.position = Vector2(340, 82); progress_bar.size = Vector2(600, 18)
	screen.add_child(progress_bar)
	hud_labels["combo"] = _label("", 34, Color(1, 0.85, 0.35))
	hud_labels["combo"].position = Vector2(440, 104); hud_labels["combo"].size = Vector2(400, 46)
	screen.add_child(hud_labels["combo"])
	boss_label = _label("", 34, Color(1, 0.85, 0.95))
	boss_label.position = Vector2(440, 148); boss_label.size = Vector2(400, 50)
	screen.add_child(boss_label)
	var swap := bool(save.data["swap_buttons"])
	_make_action_button("점프", Color(0.32, 0.80, 0.59, 0.88), 1065.0 if not swap else 45.0, runner.press_jump)
	_make_action_button("정권", Color(1, 0.38, 0.58, 0.88), 45.0 if not swap else 1065.0, runner.press_punch)

func _make_action_button(text: String, color: Color, x: float, action: Callable) -> void:
	var b := _button(text, color, 42)
	b.custom_minimum_size = Vector2(170, 115)
	b.position = Vector2(x, 590); b.size = Vector2(170, 115)
	b.button_down.connect(action)
	screen.add_child(b)

func _on_hud_changed(data: Dictionary) -> void:
	if hud_labels.is_empty():
		return
	hud_labels["hearts"].text = "♥".repeat(maxi(0, int(data["hearts"])))
	hud_labels["jelly"].text = "젤리 %d/%d" % [data["jelly"], data["total_jelly"]]
	hud_labels["score"].text = "점수 %d" % data["score"]
	if progress_bar:
		progress_bar.value = float(data["progress"]) * 100.0
	if hud_labels.has("combo"):
		if float(data.get("fever", 0.0)) > 0.0:
			hud_labels["combo"].text = "★ 피버 타임! ★"
		elif int(data.get("combo", 0)) >= 3:
			hud_labels["combo"].text = "콤보 x%d" % int(data["combo"])
		else:
			hud_labels["combo"].text = ""
	if boss_label:
		boss_label.text = "초코대왕 ♥ %d" % data["boss_hp"] if int(data["boss_hp"]) >= 0 else ""

func _show_pause() -> void:
	if paused:
		return
	paused = true
	runner.set_process(false)
	var dim := ColorRect.new()
	dim.name = "PauseDim"
	dim.color = Color(0.15, 0.10, 0.30, 0.62)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	screen.add_child(dim)
	var title := _label("잠깐 쉬어요", 56)
	title.position = Vector2(440, 120); title.size = Vector2(400, 80)
	dim.add_child(title)
	var resume := _button("계속하기", Color(0.32, 0.80, 0.59), 36)
	resume.position = Vector2(490, 235); resume.size = Vector2(300, 84)
	resume.pressed.connect(func():
		paused = false
		runner.set_process(true)
		dim.queue_free())
	dim.add_child(resume)
	var restart := _button("다시 시작", Color(0.45, 0.65, 0.95), 36)
	restart.position = Vector2(490, 345); restart.size = Vector2(300, 84)
	restart.pressed.connect(func():
		runner.set_process(true)
		_start_game(current_stage))
	dim.add_child(restart)
	var select := _button("스테이지 선택", Color(1, 0.55, 0.72), 34)
	select.position = Vector2(490, 455); select.size = Vector2(300, 84)
	select.pressed.connect(func():
		runner.set_process(true)
		_show_stage_select())
	dim.add_child(select)

func _on_stage_finished(result: Dictionary) -> void:
	save.record_clear(current_stage, int(result["stars"]), int(result["score"]), int(result["jelly"]))
	if current_stage == 9:
		_show_ending(result)
	else:
		_show_result(true, result)

func _show_ending(result: Dictionary) -> void:
	current_screen = "ending"
	_clear_screen()
	runner.visible = false
	var bg := TextureRect.new()
	bg.texture = load("res://assets/backgrounds/victory.jpg")
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	screen.add_child(bg)
	var dim := ColorRect.new()
	dim.color = Color(0.16, 0.10, 0.32, 0.35)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	screen.add_child(dim)
	var title := _label("초코대왕을 물리쳤어요!", 64, Color(1, 0.92, 0.55))
	title.position = Vector2(190, 36); title.size = Vector2(900, 90)
	screen.add_child(title)
	var sub := _label("달콤 왕국에 평화가 돌아왔어요. 현명이 최고!", 34, Color.WHITE)
	sub.position = Vector2(240, 128); sub.size = Vector2(800, 56)
	screen.add_child(sub)
	var hero_path := "res://assets/characters/custom/celebrate.png"
	if not ResourceLoader.exists(hero_path):
		hero_path = "res://assets/characters/celebrate.png"
	var hero := TextureRect.new()
	hero.texture = load(hero_path)
	hero.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	hero.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	hero.position = Vector2(440, 190); hero.size = Vector2(400, 320)
	hero.mouse_filter = Control.MOUSE_FILTER_IGNORE
	screen.add_child(hero)
	var total_stars := 0
	for key in save.data["stars"].keys():
		total_stars += int(save.data["stars"][key])
	var stats := _label("모은 별 %d/30   젤리 %d/%d   점수 %d" % [total_stars, result["jelly"], result["total_jelly"], result["score"]], 34, Color(1, 0.95, 0.80))
	stats.position = Vector2(190, 522); stats.size = Vector2(900, 56)
	screen.add_child(stats)
	var select := _button("스테이지 선택", Color(1, 0.55, 0.72), 34)
	select.custom_minimum_size = Vector2(300, 80)
	select.position = Vector2(250, 596); select.size = Vector2(300, 80)
	select.pressed.connect(_show_stage_select)
	screen.add_child(select)
	var title_btn := _button("타이틀로", Color(0.45, 0.65, 0.95), 34)
	title_btn.custom_minimum_size = Vector2(300, 80)
	title_btn.position = Vector2(730, 596); title_btn.size = Vector2(300, 80)
	title_btn.pressed.connect(_show_title)
	screen.add_child(title_btn)

func _on_stage_failed() -> void:
	_show_result(false, {})

func _show_result(cleared: bool, result: Dictionary) -> void:
	current_screen = "result"
	var dim := ColorRect.new()
	dim.color = Color(0.16, 0.10, 0.32, 0.58)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	screen.add_child(dim)
	var panel := PanelContainer.new()
	panel.position = Vector2(365, 92); panel.size = Vector2(550, 536)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(1, 0.97, 0.92, 0.98)
	sb.corner_radius_top_left = 38; sb.corner_radius_top_right = 38
	sb.corner_radius_bottom_left = 38; sb.corner_radius_bottom_right = 38
	sb.border_width_left = 6; sb.border_width_right = 6; sb.border_width_top = 6; sb.border_width_bottom = 6
	sb.border_color = Color(1, 0.55, 0.72)
	panel.add_theme_stylebox_override("panel", sb)
	dim.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 18)
	panel.add_child(box)
	box.add_child(_label("완주했어요!" if cleared else "아쉬워요, 다시 해볼까요?", 48, Color(0.36, 0.20, 0.13)))
	if cleared:
		var stars := int(result["stars"])
		box.add_child(_label("★".repeat(stars) + "☆".repeat(3 - stars), 64, Color(1, 0.72, 0.18)))
		box.add_child(_label("젤리 %d/%d   점수 %d" % [result["jelly"], result["total_jelly"], result["score"]], 32, Color(0.42, 0.32, 0.36)))
	else:
		box.add_child(_label("하트가 모두 없어졌어요.\n점프와 정권 타이밍을 다시 맞춰봐요!", 30, Color(0.42, 0.32, 0.36)))
	if cleared and current_stage < 9:
		var next := _button("다음 스테이지", Color(0.32, 0.80, 0.59), 36)
		next.custom_minimum_size = Vector2(460, 82)
		next.pressed.connect(func(): _start_game(current_stage + 1))
		box.add_child(next)
	var retry := _button("다시 하기", Color(0.45, 0.65, 0.95), 36)
	retry.custom_minimum_size = Vector2(460, 82)
	retry.pressed.connect(func(): _start_game(current_stage))
	box.add_child(retry)
	var select := _button("스테이지 선택", Color(1, 0.55, 0.72), 34)
	select.custom_minimum_size = Vector2(460, 82)
	select.pressed.connect(_show_stage_select)
	box.add_child(select)

func _show_confirm(message: String, confirm_text: String, on_confirm: Callable, on_cancel := Callable()) -> void:
	if confirm_open:
		return
	confirm_open = true
	confirm_cancel = on_cancel
	var dim := ColorRect.new()
	confirm_dim = dim
	dim.color = Color(0.14, 0.09, 0.30, 0.66)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	screen.add_child(dim)
	var panel := PanelContainer.new()
	panel.position = Vector2(365, 205); panel.size = Vector2(550, 310)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(1, 0.97, 0.92, 0.98)
	sb.corner_radius_top_left = 36; sb.corner_radius_top_right = 36
	sb.corner_radius_bottom_left = 36; sb.corner_radius_bottom_right = 36
	sb.border_width_left = 6; sb.border_width_right = 6; sb.border_width_top = 6; sb.border_width_bottom = 6
	sb.border_color = Color(1, 0.55, 0.72)
	panel.add_theme_stylebox_override("panel", sb)
	dim.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 24)
	panel.add_child(box)
	box.add_child(_label(message, 42, Color(0.36, 0.20, 0.13)))
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 24)
	box.add_child(row)
	var cancel := _button("계속하기", Color(0.45, 0.65, 0.95), 34)
	cancel.custom_minimum_size = Vector2(215, 82)
	cancel.pressed.connect(func():
		_cancel_confirm())
	row.add_child(cancel)
	var confirm := _button(confirm_text, Color(1, 0.38, 0.52), 34)
	confirm.custom_minimum_size = Vector2(215, 82)
	confirm.pressed.connect(func():
		confirm_open = false
		confirm_dim = null
		dim.queue_free()
		on_confirm.call())
	row.add_child(confirm)

func _cancel_confirm() -> void:
	if not confirm_open:
		return
	confirm_open = false
	if is_instance_valid(confirm_dim):
		confirm_dim.queue_free()
	confirm_dim = null
	if confirm_cancel.is_valid():
		confirm_cancel.call()
	confirm_cancel = Callable()

func _handle_back() -> void:
	# Android can deliver notification + KEY_BACK for one press; handle once.
	var now := Time.get_ticks_msec()
	if now - last_back_msec < 450:
		return
	last_back_msec = now
	if confirm_open:
		_cancel_confirm()
		return
	match current_screen:
		"intro":
			_show_title()
		"title":
			_show_confirm("게임을 종료할까요?", "종료", func(): get_tree().quit())
		"settings":
			_show_confirm("설정을 닫을까요?", "닫기", settings_back)
		"select":
			_show_confirm("타이틀로 돌아갈까요?", "돌아가기", _show_title)
		"result", "ending":
			_show_stage_select()
		"game":
			var was_paused := paused
			paused = true
			runner.set_process(false)
			_show_confirm("게임을 나갈까요?", "나가기", func():
				paused = false
				runner.set_process(true)
				_show_stage_select(), func():
				if not was_paused:
					paused = false
					runner.set_process(true))

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_handle_back()
	elif what == NOTIFICATION_WM_CLOSE_REQUEST:
		_handle_back()

func _input(event: InputEvent) -> void:
	if current_screen == "select" and not confirm_open:
		if event is InputEventScreenTouch:
			if event.pressed:
				drag_start_x = event.position.x
			elif drag_start_x >= 0.0:
				var dx: float = event.position.x - drag_start_x
				drag_start_x = -1.0
				if dx < -90.0 and select_first < 7:
					select_first = mini(7, select_first + 3)
					_show_stage_select()
				elif dx > 90.0 and select_first > 0:
					select_first = maxi(0, select_first - 3)
					_show_stage_select()
	if event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_ESCAPE, KEY_BACK]:
		get_viewport().set_input_as_handled()
		if current_screen == "game" and runner.running and not paused and not confirm_open:
			_show_pause()
		else:
			_handle_back()

func _unhandled_input(event: InputEvent) -> void:
	if not runner.running:
		return
	if event.is_action_pressed("ui_accept") or (event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_SPACE, KEY_UP, KEY_W]):
		runner.press_jump()
	elif event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_J, KEY_F, KEY_X]:
		runner.press_punch()

