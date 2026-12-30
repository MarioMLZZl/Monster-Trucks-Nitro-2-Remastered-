class_name Ui
extends CanvasLayer
## Menus and race display. Built in code on a 1280 x 720 base that stretches to
## the phone's screen.

signal start_race(index: int)
signal pause_race
signal resume_race
signal restart_race
signal quit_race
signal settings_changed

const GOLD := Color(1.0, 0.78, 0.25)
const DARK := Color(0.03, 0.04, 0.06, 0.80)
const IMG := "res://assets/ui/"

var gas: GasSlider
var flip_up: HoldButton
var flip_down: HoldButton

var _font: Font = preload("res://assets/ui/BebasNeue-Regular.ttf")
var _root: Control
var _screens := {}
var _screen := ""
var _back_from_setup := "title"
var _tracks: Array[int] = []
var _track := 0 # position in _tracks
var _swipe_from := Vector2.INF

var _time: Label
var _speed: Label
var _place: TextureRect
var _bar: TrackBar
var _message: TextureRect
var _count: Label
var _lights: Array[TextureRect] = []
var _light_box: Control
var _tilt_hint: Label
var _select := {}
var _results := {}
var _setup := {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	var theme := Theme.new()
	theme.default_font = _font
	theme.default_font_size = 30
	_root.theme = theme
	_tracks = GameData.available()
	_build_hud()
	_build_title()
	_build_select()
	_build_setup()
	_build_how_to()
	_build_awards()
	_build_pause()
	_build_results()
	get_viewport().size_changed.connect(_fit)
	_fit()


## Keep everything clear of notches and rounded corners.
func _fit() -> void:
	var win := Vector2(DisplayServer.window_get_size())
	var view := _root.get_viewport_rect().size
	if win.x <= 0 or win.y <= 0:
		return
	var left := 0.0
	var right := 0.0
	if OS.has_feature("mobile"):
		var safe := DisplayServer.get_display_safe_area()
		left = maxf(0, safe.position.x) * view.x / win.x
		right = maxf(0, win.x - safe.end.x) * view.x / win.x
	for s in _screens.values():
		s.offset_left = left
		s.offset_right = -right


# ---------- small builders ----------
func _new_screen(name: String, shade := 0.0) -> Control:
	var c := Control.new()
	c.name = name
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.visible = false
	_root.add_child(c)
	_screens[name] = c
	if shade > 0.0:
		var r := ColorRect.new()
		r.color = Color(0, 0, 0, shade)
		r.set_anchors_preset(Control.PRESET_FULL_RECT)
		r.offset_left = -400; r.offset_right = 400
		c.add_child(r)
	return c


## Places a control relative to an anchor point (0..1 of the screen).
func _put(parent: Control, c: Control, anchor: Vector2, pos: Vector2, size: Vector2) -> Control:
	parent.add_child(c)
	c.anchor_left = anchor.x; c.anchor_right = anchor.x
	c.anchor_top = anchor.y; c.anchor_bottom = anchor.y
	c.offset_left = pos.x; c.offset_top = pos.y
	c.offset_right = pos.x + size.x; c.offset_bottom = pos.y + size.y
	return c


func _label(parent: Control, text: String, anchor: Vector2, pos: Vector2, size: Vector2, font_size := 30, color := Color.WHITE, align := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.75))
	l.add_theme_constant_override("shadow_offset_x", 2)
	l.add_theme_constant_override("shadow_offset_y", 2)
	l.horizontal_alignment = align
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_put(parent, l, anchor, pos, size)
	return l


func _image(parent: Control, name: String, anchor: Vector2, pos: Vector2, size: Vector2) -> TextureRect:
	var t := TextureRect.new()
	if name != "":
		t.texture = _texture(name)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_put(parent, t, anchor, pos, size)
	return t


func _texture(name: String) -> Texture2D:
	for ext in [".png", ".jpg"]:
		if ResourceLoader.exists(IMG + name + ext):
			return load(IMG + name + ext)
	return null


func _panel(parent: Control, anchor: Vector2, pos: Vector2, size: Vector2, color := DARK) -> Panel:
	var p := Panel.new()
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.set_corner_radius_all(16)
	s.set_border_width_all(2)
	s.border_color = Color(0.7, 0.74, 0.8, 0.35)
	p.add_theme_stylebox_override("panel", s)
	_put(parent, p, anchor, pos, size)
	return p


## Round button from the supplied artwork (the words are part of the picture).
func _round(parent: Control, image: String, anchor: Vector2, center: Vector2, size: float, action: Callable, sound := "MenuSelectMario") -> TextureButton:
	var b := TextureButton.new()
	b.texture_normal = _texture(image)
	b.ignore_texture_size = true
	b.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	_put(parent, b, anchor, center - Vector2.ONE * size * 0.5, Vector2.ONE * size)
	b.pivot_offset = Vector2.ONE * size * 0.5
	b.button_down.connect(func(): b.scale = Vector2.ONE * 0.93; b.modulate = Color(1.35, 1.25, 1.1))
	b.button_up.connect(func(): b.scale = Vector2.ONE; b.modulate = Color.WHITE)
	b.pressed.connect(func():
		if sound != "": Sound.play(sound)
		action.call())
	return b


func _button(parent: Control, text: String, anchor: Vector2, pos: Vector2, size: Vector2, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 28)
	for st in [["normal", Color(0.03, 0.04, 0.06, 0.7)], ["hover", Color(0.10, 0.11, 0.14, 0.8)], ["pressed", Color(0.9, 0.5, 0.08, 0.9)]]:
		var s := StyleBoxFlat.new()
		s.bg_color = st[1]
		s.set_corner_radius_all(14)
		s.set_border_width_all(2)
		s.border_color = Color(0.72, 0.76, 0.82, 0.6)
		b.add_theme_stylebox_override(st[0], s)
	_put(parent, b, anchor, pos, size)
	b.pressed.connect(action)
	return b


func show_screen(name: String) -> void:
	_screen = name
	for k in _screens:
		_screens[k].visible = k == name or (k == "hud" and name == "pause")


func current() -> String:
	return _screen


# ---------- title ----------
func _build_title() -> void:
	var s := _new_screen("title")
	_image(s, "LogoMario", Vector2(0.27, 0), Vector2(-270, 24), Vector2(540, 440))
	_round(s, "button_howtorace_large", Vector2(0.27, 1), Vector2(-205, -122), 170, func(): show_screen("how_to"))
	_round(s, "button_startgame", Vector2(0.27, 1), Vector2(0, -130), 220, open_select)
	_round(s, "button_setup", Vector2(0.27, 1), Vector2(205, -122), 212, func(): open_setup("title"))
	_round(s, "button_garage", Vector2(1, 1), Vector2(-120, -122), 212, open_awards)
	_button(s, "BONUS $", Vector2(1, 0), Vector2(-200, 24), Vector2(180, 60), _on_bonus_pressed)
	_label(s, "v" + str(ProjectSettings.get_setting("application/config/version")), Vector2(1, 1), Vector2(-170, -34), Vector2(150, 26), 20, Color(1, 1, 1, 0.6), HORIZONTAL_ALIGNMENT_RIGHT)


func _on_bonus_pressed() -> void:
	if Save.formula_unlocked:
		Sound.play("menu_invalid")
		return
	if Save.money < 1:
		Sound.play("menu_invalid")
		return
	Save.money -= 1
	Save.formula_unlocked = true
	Save.store()
	Sound.play("purchase")


# ---------- track selection ----------
func open_select(index := -1) -> void:
	if index in _tracks:
		_track = _tracks.find(index)
	_refresh_select()
	show_screen("select")


func _build_select() -> void:
	var s := _new_screen("select", 0.45)
	var p := _panel(s, Vector2(0.5, 0.5), Vector2(-430, -330), Vector2(860, 470))
	_select.league = _image(p, "", Vector2(0.5, 0), Vector2(-190, 8), Vector2(380, 116))
	_select.card = _image(p, "", Vector2(0, 0), Vector2(20, 130), Vector2(820, 205))
	_select.lock = _image(p, "locked", Vector2(0.5, 0), Vector2(-60, 170), Vector2(120, 116))
	_select.name = _label(p, "", Vector2(0, 0), Vector2(36, 134), Vector2(600, 56), 46)
	_select.info = _label(p, "", Vector2(0, 0), Vector2(36, 290), Vector2(780, 40), 28, GOLD)
	_select.number = _label(p, "", Vector2(1, 0), Vector2(-240, 134), Vector2(204, 40), 26, Color.WHITE, HORIZONTAL_ALIGNMENT_RIGHT)
	_select.sprints = []
	for i in 3:
		var b := _image(p, GameData.SPRINT_IMAGES[i], Vector2(0, 1), Vector2(30 + i * 190, -132), Vector2(170, 104))
		_select.sprints.append([b, _label(p, "", Vector2(0, 1), Vector2(30 + i * 190, -34), Vector2(170, 28), 22, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)])
	_select.best = _label(p, "", Vector2(1, 1), Vector2(-250, -130), Vector2(230, 120), 22, Color(0.6, 0.85, 1.0), HORIZONTAL_ALIGNMENT_RIGHT)
	_select.prev = _round(s, "button_arrow_prev", Vector2(0.5, 0.5), Vector2(-510, -90), 180, _step_track.bind(-1), "MenuArrowMario")
	_select.next = _round(s, "button_arrow_next", Vector2(0.5, 0.5), Vector2(510, -90), 180, _step_track.bind(1), "MenuArrowMario")
	var box := _image(s, "moneybox", Vector2(0.5, 1), Vector2(-430, -160), Vector2(330, 90))
	_select.money = _label(box, "", Vector2(0, 0), Vector2(105, 16), Vector2(195, 56), 38, GOLD, HORIZONTAL_ALIGNMENT_RIGHT)
	_select.start = _round(s, "button_nextrace", Vector2(0.5, 1), Vector2(60, -112), 210, _race, "")
	_round(s, "button_back", Vector2(0.5, 1), Vector2(330, -112), 200, func(): show_screen("title"))


## Swiping across the card changes track too.
func _input(e: InputEvent) -> void:
	if _screen != "select" or _tracks.size() < 2:
		return
	if e is InputEventScreenTouch and e.index == 0:
		var at: Vector2 = _root.get_viewport().get_screen_transform().affine_inverse() * e.position
		if e.pressed:
			_swipe_from = at if _select.card.get_global_rect().has_point(at) else Vector2.INF
		elif _swipe_from != Vector2.INF and absf(at.x - _swipe_from.x) > 90.0:
			Sound.play("MenuArrowMario")
			_step_track(-1 if at.x > _swipe_from.x else 1)


func _step_track(d: int) -> void:
	_track = posmod(_track + d, _tracks.size())
	_refresh_select()


func _refresh_select() -> void:
	var i := _tracks[_track]
	var t: Array = GameData.TRACKS[i]
	var won := Save.trophy(t[1])
	var league_index := mini(i / 4, GameData.LEAGUES.size() - 1)
	_select.league.texture = _texture(GameData.LEAGUES[league_index][1])
	_select.card.texture = _texture("card_" + t[1])
	_select.name.text = t[0]
	var next := Save.next_sprint(t[1])
	var lock := GameData.lock_reason(i)
	var fee := GameData.fee(i)
	_select.info.text = lock if lock != "" else "%s  -  win $%s%s" % [GameData.SPRINTS[next - 1], cash(t[3][next - 1]), "  -  entry fee $%s" % cash(fee) if fee > 0 else ""]
	_select.lock.visible = lock != ""
	_select.card.modulate = Color(0.4, 0.4, 0.45) if lock != "" else Color.WHITE
	_select.start.modulate = Color(0.55, 0.55, 0.6) if lock != "" else Color.WHITE
	_select.number.text = "%d of %d" % [i + 1, GameData.TRACKS.size()]
	for k in 3:
		var state := "WON" if k < won else ("NEXT" if k == won else "LOCKED")
		_select.sprints[k][0].modulate = Color.WHITE if k <= won else Color(0.35, 0.35, 0.4)
		_select.sprints[k][1].text = state
		_select.sprints[k][1].add_theme_color_override("font_color", GOLD if k < won else Color.WHITE if k == won else Color(0.6, 0.6, 0.65))
	var lines := ["BEST TIMES"]
	var times := Save.best_times(t[1])
	for k in 3:
		lines.append("%d.  %s" % [k + 1, clock(times[k]) if k < times.size() else "-:--.--"])
	_select.best.text = "\n".join(lines)
	_select.money.text = "$" + cash(Save.money)
	_select.prev.visible = _tracks.size() > 1
	_select.next.visible = _tracks.size() > 1


func _race() -> void:
	var i := _tracks[_track]
	if GameData.lock_reason(i) != "":
		Sound.play("menu_invalid")
		return
	Sound.play("MenuSelectMario")
	start_race.emit(i)


# ---------- setup ----------
func open_setup(from: String) -> void:
	_back_from_setup = from
	_refresh_setup()
	show_screen("setup")


func _build_setup() -> void:
	var s := _new_screen("setup", 0.45)
	var p := _panel(s, Vector2(0.5, 0.5), Vector2(-370, -345), Vector2(740, 492))
	_label(p, "SETUP", Vector2(0.5, 0), Vector2(-200, 10), Vector2(400, 60), 50, GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	var rows := [["sound", "Sound"], ["tilt_steering", "Tilt the phone to turn the truck"], ["flip_buttons", "Show FLIP buttons"], ["shadows", "Shadows (turn off if the game is slow)"], ["open_all", "Open all tracks, without fees"]]
	for i in rows.size():
		var key: String = rows[i][0]
		_label(p, rows[i][1], Vector2(0, 0), Vector2(36, 74 + i * 64), Vector2(500, 54), 32)
		_setup[key] = _button(p, "", Vector2(1, 0), Vector2(-176, 74 + i * 64), Vector2(140, 54), func():
			Save.set(key, not Save.get(key))
			Save.store()
			Sound.apply()
			Sound.play("MenuSelectMario")
			_refresh_setup()
			settings_changed.emit())
	_label(p, "Tilt sensitivity", Vector2(0, 0), Vector2(36, 394), Vector2(300, 54), 32)
	var step := func(d: float):
		Save.tilt_strength = clampf(snappedf(Save.tilt_strength + d, 0.1), 0.5, 2.0)
		Save.store()
		Sound.play("MenuArrowMario")
		_refresh_setup()
	_button(p, "-", Vector2(1, 0), Vector2(-296, 394), Vector2(70, 54), step.bind(-0.1))
	_setup.strength = _label(p, "", Vector2(1, 0), Vector2(-222, 394), Vector2(112, 54), 32, GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	_button(p, "+", Vector2(1, 0), Vector2(-106, 394), Vector2(70, 54), step.bind(0.1))
	_round(s, "button_back", Vector2(0.5, 1), Vector2(0, -112), 200, close_setup)
	_label(s, "Made with Godot Engine (godotengine.org/license)", Vector2(0, 1), Vector2(20, -44), Vector2(600, 30), 20, Color(1, 1, 1, 0.55))


func close_setup() -> void:
	show_screen(_back_from_setup)


func _refresh_setup() -> void:
	for k in ["sound", "tilt_steering", "flip_buttons", "shadows", "open_all"]:
		_setup[k].text = "ON" if Save.get(k) else "OFF"
		_setup[k].add_theme_color_override("font_color", GOLD if Save.get(k) else Color(0.6, 0.6, 0.65))
	_setup.strength.text = "%d%%" % roundi(Save.tilt_strength * 100)


# ---------- how to race ----------
func _build_how_to() -> void:
	var s := _new_screen("how_to", 0.45)
	var p := _panel(s, Vector2(0.5, 0.5), Vector2(-470, -330), Vector2(940, 460))
	_label(p, "HOW TO RACE", Vector2(0.5, 0), Vector2(-300, 10), Vector2(600, 60), 50, GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	var l := _label(p, "GAS   Slide the lever right to accelerate, left to brake and reverse. It stays where you leave it.\n \nTILT   Turn the phone like a steering wheel to lift or lower the nose, or hold the FLIP buttons.\n \nNITRO   Drive through the blue bottles for a boost.\n \nFLIP NITRO   Turn the truck right over in the air and land on both axles for an extra boost.\n \nWIN   Beat the see-through rival to win money and unlock the next sprint.",
		Vector2(0, 0), Vector2(40, 78), Vector2(860, 366), 26)
	l.add_theme_constant_override("line_spacing", -1)
	l.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_round(s, "button_back", Vector2(0.5, 1), Vector2(0, -112), 200, func(): show_screen("title"))


# ---------- awards ----------
var _awards: Array = []


func _build_awards() -> void:
	var s := _new_screen("awards", 0.45)
	var p := _panel(s, Vector2(0.5, 0.5), Vector2(-430, -330), Vector2(860, 450))
	_label(p, "AWARDS", Vector2(0.5, 0), Vector2(-200, 10), Vector2(400, 60), 50, GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	for a in GameData.AWARDS.size():
		var y := 82 + a * 88
		var name := _label(p, GameData.AWARDS[a][0], Vector2(0, 0), Vector2(36, y), Vector2(420, 44), 38)
		_label(p, "%s  -  opens %s" % [GameData.AWARDS[a][1], GameData.TRACKS[GameData.FIRST_AWARD_TRACK + a][0]], Vector2(0, 0), Vector2(36, y + 40), Vector2(640, 32), 25, Color(0.75, 0.8, 0.88))
		var state := _label(p, "", Vector2(1, 0), Vector2(-196, y + 10), Vector2(160, 50), 34, GOLD, HORIZONTAL_ALIGNMENT_RIGHT)
		_awards.append([name, state])
	_round(s, "button_back", Vector2(0.5, 1), Vector2(0, -112), 200, func(): show_screen("title"))


func open_awards() -> void:
	for a in _awards.size():
		var won: bool = a in Save.awards
		var done := 0
		for t in range(a, GameData.FIRST_AWARD_TRACK, 4):
			if Save.trophy(GameData.TRACKS[t][1]) >= 3:
				done += 1
		_awards[a][1].text = "WON" if won else ("$" + cash(Save.money) if a == 0 else "%d of 5" % done)
		_awards[a][1].add_theme_color_override("font_color", GOLD if won else Color(0.65, 0.7, 0.78))
		_awards[a][0].add_theme_color_override("font_color", GOLD if won else Color.WHITE)
	show_screen("awards")


# ---------- race display ----------
func _build_hud() -> void:
	var h := _new_screen("hud")
	var tap := Button.new() # the original's shortcut: tap mid-screen to pause
	tap.flat = true
	tap.focus_mode = Control.FOCUS_NONE
	for st in ["normal", "hover", "pressed"]:
		tap.add_theme_stylebox_override(st, StyleBoxEmpty.new())
	_put(h, tap, Vector2(0.5, 0.5), Vector2(-260, -150), Vector2(520, 260))
	tap.pressed.connect(func(): pause_race.emit())
	var box := _panel(h, Vector2(0, 0), Vector2(20, 14), Vector2(210, 70))
	_label(box, "TIME", Vector2(0, 0), Vector2(14, 2), Vector2(100, 24), 20, GOLD)
	_time = _label(box, "0:00.00", Vector2(0, 0), Vector2(14, 22), Vector2(190, 46), 44)
	_place = _image(h, "position_1st", Vector2(0, 0), Vector2(242, 8), Vector2(80, 82))
	_button(h, "RESTART", Vector2(0, 0), Vector2(20, 96), Vector2(150, 50), func(): restart_race.emit())
	_speed = _label(h, "", Vector2(1, 0), Vector2(-220, 12), Vector2(200, 44), 34, Color.WHITE, HORIZONTAL_ALIGNMENT_RIGHT)
	_button(h, "PAUSE", Vector2(1, 0), Vector2(-150, 60), Vector2(130, 50), func(): pause_race.emit())
	_bar = TrackBar.new()
	_bar.font = _font
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_put(h, _bar, Vector2(0.5, 0), Vector2(-250, 14), Vector2(500, 70))
	_light_box = _image(h, "start_lightbox", Vector2(0.5, 0.5), Vector2(110, -200), Vector2(254, 157))
	for i in 3:
		var l := _image(_light_box, "start_light", Vector2(0.5, 0.5), Vector2([-77, -2, 72][i] - 52, 20 - 53), Vector2(105, 107))
		_lights.append(l)
	_message = _image(h, "", Vector2(0.5, 0.5), Vector2(-170, -230), Vector2(340, 148))
	_count = _label(h, "", Vector2(0.5, 0.5), Vector2(-250, -230), Vector2(500, 150), 110, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	gas = GasSlider.new()
	gas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(gas)
	gas.anchor_left = 0.5; gas.anchor_right = 0.5; gas.anchor_top = 1; gas.anchor_bottom = 1
	gas.offset_left = -392; gas.offset_right = 392; gas.offset_top = -78; gas.offset_bottom = -26
	_label(h, "REVERSE", Vector2(0.5, 1), Vector2(-380, -112), Vector2(160, 28), 22)
	_label(h, "IDLE", Vector2(0.5, 1), Vector2(-60, -112), Vector2(120, 28), 22, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	_label(h, "FULL", Vector2(0.5, 1), Vector2(220, -112), Vector2(160, 28), 22, Color.WHITE, HORIZONTAL_ALIGNMENT_RIGHT)
	flip_up = _hold(h, "< FLIP", Vector2(0, 1), Vector2(20, -196))
	flip_down = _hold(h, "FLIP >", Vector2(1, 1), Vector2(-180, -196))


func _hold(parent: Control, text: String, anchor: Vector2, pos: Vector2) -> HoldButton:
	var b := HoldButton.new()
	b.text = text
	b.font = _font
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_put(parent, b, anchor, pos, Vector2(160, 84))
	return b


func open_hud(truck: Dictionary) -> void:
	var icon: String = truck.name.to_lower()
	_bar.player_image = _texture("marker_" + icon)
	_bar.rival_image = _texture("marker_" + icon + "_rival")
	flip_up.visible = Save.flip_buttons
	flip_down.visible = Save.flip_buttons
	gas.set_value(0.0)
	set_message("")
	set_count("")
	show_screen("hud")


func update_hud(time: float, first: bool, kmh: float, player: float, rival: float) -> void:
	_time.text = clock(time)
	_speed.text = "%d km/h" % roundi(kmh)
	_place.visible = time > 0.4
	_place.texture = _texture("position_1st" if first else "position_2nd")
	_bar.player = player
	_bar.rival = rival
	_bar.queue_redraw()


func set_lights(count: int, visible: bool) -> void:
	_light_box.visible = visible
	for i in 3:
		_lights[i].visible = i < count


func set_message(image: String) -> void:
	_message.texture = _texture(image) if image != "" else null


func set_count(text: String) -> void:
	_count.text = text


# ---------- pause ----------
func _build_pause() -> void:
	var s := _new_screen("pause", 0.5)
	_label(s, "PAUSED", Vector2(0.5, 0.5), Vector2(-300, -200), Vector2(600, 110), 96, GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	_round(s, "button_continue", Vector2(0.5, 0.5), Vector2(-240, 30), 240, func(): resume_race.emit())
	_round(s, "button_again", Vector2(0.5, 0.5), Vector2(0, 30), 240, func(): restart_race.emit())
	_round(s, "button_mainmenu", Vector2(0.5, 0.5), Vector2(240, 30), 240, func(): quit_race.emit())


# ---------- results ----------
func _build_results() -> void:
	var s := _new_screen("results", 0.35)
	var p := _panel(s, Vector2(0.5, 0.5), Vector2(-400, -330), Vector2(800, 450), Color(0.03, 0.04, 0.06, 0.9))
	_results.title = _label(p, "", Vector2(0.5, 0), Vector2(-380, 12), Vector2(760, 84), 76, GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	_results.place = _image(p, "position_1st", Vector2(0, 0), Vector2(40, 116), Vector2(150, 156))
	_results.text = _label(p, "", Vector2(0, 0), Vector2(220, 102), Vector2(330, 196), 31)
	_results.best = _label(p, "", Vector2(1, 0), Vector2(-260, 108), Vector2(230, 180), 28, Color(0.6, 0.85, 1.0), HORIZONTAL_ALIGNMENT_RIGHT)
	_results.award = _label(p, "", Vector2(0.5, 1), Vector2(-380, -172), Vector2(760, 36), 30, GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	_results.badge = _image(p, "", Vector2(0, 1), Vector2(40, -146), Vector2(190, 122))
	var box := _image(p, "moneybox", Vector2(1, 1), Vector2(-500, -140), Vector2(470, 111))
	_results.money = _label(box, "", Vector2(0, 0), Vector2(150, 22), Vector2(275, 66), 46, GOLD, HORIZONTAL_ALIGNMENT_RIGHT)
	_results.again = _round(s, "button_again", Vector2(0.5, 1), Vector2(-150, -112), 200, func(): restart_race.emit())
	_results.go_on = _round(s, "button_continue", Vector2(0.5, 1), Vector2(150, -112), 200, func(): quit_race.emit())


func open_results(r: Dictionary) -> void:
	_results.title.text = ("CHAMPION!" if r.sprint == 3 else "YOU WIN!") if r.won else "YOU LOST"
	_results.title.add_theme_color_override("font_color", GOLD if r.won else Color(0.8, 0.84, 0.9))
	_results.place.texture = _texture("position_1st" if r.won else "position_2nd")
	var rival: String = clock(r.rival) if r.rival < INF else "not finished"
	_results.text.text = "%s\n%s\nYour time  %s\nRival  %s\n%s" % [r.track, GameData.SPRINTS[r.sprint - 1], clock(r.time), rival, ("Prize  $" + cash(r.prize)) if r.won else "No prize - free retry"]
	var lines := ["NEW RECORD!" if r.record else "BEST TIMES"]
	for i in r.best.size():
		lines.append("%d.  %s" % [i + 1, clock(r.best[i])])
	_results.best.text = "\n".join(lines)
	_results.award.text = "New award:  " + ", ".join(r.awards) if not r.awards.is_empty() else ""
	_results.badge.texture = _texture(GameData.SPRINT_IMAGES[r.sprint - 1])
	_results.badge.modulate = Color.WHITE if r.won else Color(0.35, 0.35, 0.4)
	_results.money.text = "$" + cash(Save.money)
	_results.again.texture_normal = _texture("button_again" if r.won else "button_retry")
	show_screen("results")


static func cash(v: int) -> String:
	var s := str(v)
	var i := s.length() - 3
	while i > 0:
		s = s.insert(i, ",")
		i -= 3
	return s


static func clock(t: float) -> String:
	var c := roundi(t * 100.0)
	return "%d:%02d.%02d" % [c / 6000, (c / 100) % 60, c % 100]
