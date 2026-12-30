extends Node
## Runs the game: menu, start lights, race, results. Rules and timings come from
## the original game.

enum State { MENU, COUNTDOWN, RACING, FINISHING, RESULTS }

const FIRST_LIGHT := 0.9
const LIGHT_STEP := 0.5
const FINISH_DELAY := 2.0

var state := State.MENU
var race: Race
var index := 0
var sprint := 1

var _ui: Ui
var _backdrop: Node3D
var _backdrop_truck: Node3D
var _backdrop_camera: Camera3D
var _clock := 0.0
var _lights := 0
var _message_left := 0.0
var _pay_again := false # after a win, racing again costs the entry fee
var _resume_left := 0.0
var _resume_beep := 0
var _keys_tilt := 0.0
var _test: TestRun


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	randomize()
	_ui = Ui.new()
	add_child(_ui)
	_ui.start_race.connect(enter_race)
	_ui.pause_race.connect(pause)
	_ui.resume_race.connect(resume)
	_ui.restart_race.connect(restart)
	_ui.quit_race.connect(to_menu)
	_ui.settings_changed.connect(_apply_settings)
	_open_backdrop()
	_ui.show_screen("title")
	Sound.music("MenuMusicMario", 0.52)
	Sound.say("WelcomeMario")
	if "--test" in OS.get_cmdline_user_args():
		_test = TestRun.new()
		_test.main = self
		_test.ui = _ui
		add_child(_test)


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT:
			if _test == null:
				pause()
		NOTIFICATION_WM_GO_BACK_REQUEST:
			_back()


## Android's back button and Esc.
func _back() -> void:
	match _ui.current():
		"title": get_tree().quit()
		"select", "how_to", "awards": _ui.show_screen("title")
		"setup": _ui.close_setup()
		"hud": pause()
		"pause": resume()
		"results": to_menu()


# ---------- menu backdrop: the truck waiting on its track ----------
func _open_backdrop() -> void:
	_backdrop = Node3D.new()
	add_child(_backdrop)
	move_child(_backdrop, 0)
	var i := GameData.available()[0]
	var track: Track = (load(GameData.scene_path(i)) as PackedScene).instantiate()
	_backdrop.add_child(track)
	(track.get_node("Sun") as DirectionalLight3D).shadow_enabled = Save.shadows
	var spec := GameData.truck(i)
	_backdrop_truck = (load(spec.model) as PackedScene).instantiate()
	_backdrop.add_child(_backdrop_truck)
	# Stand it on the road past the start gate, as the original driver passed there.
	var line := Rival.read(GameData.TRACKS[i][1], 1)
	var k := 1
	while k + 4 < line.size() and line[k + 1] < track.start.global_position.x + 19.0:
		k += 4
	_backdrop_truck.global_position = Vector3(line[k + 1], line[k + 2], line[0])
	_backdrop_truck.rotation.z = deg_to_rad(line[k + 3])
	for axle in spec.wheels:
		for side in ["Near", "Far"]:
			var w := _backdrop_truck.find_child(axle + side, true, false) as Node3D
			if w:
				w.position.y += TruckSpecs.sag(spec, axle)
	_backdrop_camera = Camera3D.new()
	_backdrop_camera.fov = 42
	_backdrop_camera.h_offset = -2.6 # leaves the left side to the logo
	_backdrop_camera.far = 1200
	_backdrop.add_child(_backdrop_camera)
	_backdrop_camera.current = true


func _close_backdrop() -> void:
	if _backdrop:
		_backdrop.free()
		_backdrop = null


func _apply_settings() -> void:
	if _backdrop:
		(_backdrop.get_child(0).get_node("Sun") as DirectionalLight3D).shadow_enabled = Save.shadows
	if race:
		race.apply_quality()


# ---------- race ----------
func start_race(i: int) -> void:
	get_tree().paused = false
	_resume_left = 0.0
	index = i
	var t: Array = GameData.TRACKS[i]
	sprint = Save.next_sprint(t[1])
	if _test:
		sprint = _test.sprint
	_close_backdrop()
	if race:
		race.free()
	race = Race.new()
	race.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(race)
	move_child(race, 0)
	race.setup(i, sprint)
	race.finished.connect(_on_finish)
	race.fell.connect(func(): start_race.call_deferred(index), CONNECT_ONE_SHOT)
	race.truck.nitro_picked_up.connect(func(): Sound.play("NitroCollectMario"))
	race.truck.nitro_used.connect(func():
		Sound.play(race.truck.spec.nitro_sound)
		_ui.gas.set_value(1.0))
	race.truck.flipped.connect(func(_n):
		_say("messagebox_flipnitro")
		Sound.play("item_nitro_collect_flip"))
	race.truck.flip_failed.connect(func():
		_say("messagebox_flipfailed")
		Sound.play("item_nitro_collect_failure"))
	state = State.COUNTDOWN
	_clock = 0.0
	_lights = 0
	_keys_tilt = 0.0
	_ui.open_hud(race.truck.spec)
	_ui.set_lights(0, true)
	Sound.music("", 0.0, 1.0)
	Sound.any(["vo_start_getready_01", "vo_start_getready_02"])


## From the menu: pays the entry fee.
func enter_race(i: int) -> void:
	var fee := GameData.fee(i)
	if fee > 0:
		Save.money = maxi(0, Save.money - fee)
		Save.store()
		Sound.play("purchase")
	start_race(i)


## Free while racing and after a defeat, as in the original.
func restart() -> void:
	if state == State.RESULTS and _pay_again:
		if GameData.lock_reason(index) != "":
			Sound.play("menu_invalid")
			return
		enter_race(index)
	else:
		start_race(index)


func _say(image: String) -> void:
	_ui.set_message(image)
	_message_left = 1.0


func pause() -> void:
	if race == null or get_tree().paused or not state in [State.COUNTDOWN, State.RACING]:
		return
	get_tree().paused = true
	_ui.set_count("")
	_ui.show_screen("pause")


## Three seconds to get the fingers back in place.
func resume() -> void:
	if not get_tree().paused or _resume_left > 0.0:
		return
	_ui.show_screen("hud")
	_resume_left = 3.0
	_resume_beep = 0


func to_menu() -> void:
	get_tree().paused = false
	_resume_left = 0.0
	if race:
		race.free()
		race = null
	state = State.MENU
	_open_backdrop()
	Sound.music("MenuMusicMario", 0.52)
	# Once a track is fully won, suggest the next one.
	_ui.open_select(index + 1 if Save.trophy(GameData.TRACKS[index][1]) >= 3 else index)


func _on_finish() -> void:
	state = State.FINISHING
	_clock = 0.0
	Sound.play("GoalMario")


func _show_results() -> void:
	state = State.RESULTS
	race.truck.allow_drive = false
	var t: Array = GameData.TRACKS[index]
	var won := race.rival.finish_time >= race.time
	var rival_time := race.rival.expected_finish()
	var record := Save.add_time(t[1], race.time)
	var prize: int = t[3][sprint - 1] if won else 0
	Save.money += prize
	if won and sprint > Save.trophy(t[1]):
		Save.trophies[t[1]] = sprint
	_pay_again = won
	var awards := GameData.check_awards()
	Save.store()
	Sound.music("music_results", 0.46)
	Sound.any(["vo_results_awesome_01", "vo_results_awesome_02"] if won else ["vo_results_nevermind_01", "vo_results_nevermind_02"])
	_ui.set_message("")
	_ui.open_results({track = t[0], sprint = sprint, won = won, record = record, time = race.time, rival = rival_time, best = Save.best_times(t[1]), prize = prize, awards = awards, fee = GameData.fee(index)})


func _unhandled_key_input(e: InputEvent) -> void:
	if not e.is_pressed() or e.is_echo():
		return
	match e.keycode:
		KEY_ESCAPE: _back()
		KEY_R:
			if race and not get_tree().paused and state != State.RESULTS:
				start_race(index)


func _process(delta: float) -> void:
	if _backdrop:
		_clock += delta
		var a := deg_to_rad(30.0 + 14.0 * sin(_clock * 0.18))
		var c := _backdrop_truck.global_position + Vector3(0.6, 0.2, 0)
		_backdrop_camera.look_at_from_position(c + Vector3(sin(a) * 11.5, 1.1, cos(a) * 11.5), c + Vector3(0, 0.35, 0))
		return
	if race == null:
		return
	if get_tree().paused:
		_tick_resume(delta)
		return
	if _message_left > 0.0:
		_message_left -= delta
		if _message_left <= 0.0:
			_ui.set_message("")
	match state:
		State.COUNTDOWN:
			_clock += delta
			var n := 0 if _clock < FIRST_LIGHT else mini(3, 1 + int((_clock - FIRST_LIGHT) / LIGHT_STEP))
			if n != _lights:
				_lights = n
				_ui.set_lights(n, true)
				Sound.play("StartCounterGoMario" if n == 3 else "StartCounterMario")
				if n == 3:
					state = State.RACING
					race.go()
					_ui.gas.set_value(1.0)
			_controls(delta)
		State.RACING:
			_controls(delta)
			if race.time > 0.6:
				_ui.set_lights(0, false)
			if race.truck.shown_position().y < race.track.lowest_y - 120.0:
				start_race(index)
				return
		State.FINISHING:
			_controls(delta)
			_clock += delta
			if _clock >= FINISH_DELAY:
				_show_results()
				return
		State.RESULTS:
			return
	_ui.update_hud(race.time, race.leading(), race.truck.speed * 3.6, race.track.progress(race.player_x()), race.track.progress(race.rival.global_position.x))


func _tick_resume(delta: float) -> void:
	if _resume_left <= 0.0:
		return
	_resume_left -= delta
	var n := ceili(_resume_left)
	if n != _resume_beep and n > 0:
		_resume_beep = n
		_ui.set_count(str(n))
		Sound.play("StartCounterMario")
	if _resume_left <= 0.0:
		_ui.set_count("")
		get_tree().paused = false


## Gas from the lever (W/S on a keyboard), attitude from the phone's tilt, the
## FLIP buttons or A/D.
func _controls(delta: float) -> void:
	if _test and _test.driving:
		var c := _test.steer()
		race.truck.throttle = c.x
		race.truck.tilt = c.y
		return
	var gas := _ui.gas.value
	if Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP):
		gas = 1.0
	elif Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN):
		gas = -1.0
	race.truck.throttle = gas
	var want := 0.0
	if _ui.flip_up.held or Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT):
		want -= 1.0
	if _ui.flip_down.held or Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT):
		want += 1.0
	_keys_tilt = move_toward(_keys_tilt, want, delta * (8.0 if want == 0.0 else 5.0))
	var tilt := _keys_tilt
	race.camera.device_roll = 0.0
	if Save.tilt_steering and absf(_keys_tilt) < 0.01:
		var g := Input.get_gravity()
		if g.length() < 0.5:
			g = Input.get_accelerometer()
		if g.length() > 0.5:
			g = g.normalized()
			tilt = clampf(g.x * Save.tilt_strength, -1.0, 1.0)
			race.camera.device_roll = clampf(g.x, -1.0, 1.0) * (1.0 - absf(g.z))
	race.truck.tilt = tilt
