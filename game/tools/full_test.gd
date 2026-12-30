extends RefCounted
## Plays the whole game with simulated touches and checks what happens.

var t: TestRun
var folder := ""
var failures := 0


func check(what: String, ok: bool, extra = "") -> void:
	if not ok:
		failures += 1
	print("%s  %s  %s" % ["ok  " if ok else "FAIL", what, extra])


func frames(n: int) -> void:
	for i in n:
		await t.get_tree().process_frame


func shot(name: String) -> void:
	if folder != "":
		# Drawing is off between pictures (needs --fixed-fps): the test runs far faster.
		RenderingServer.render_loop_enabled = true
		await frames(5)
		await RenderingServer.frame_post_draw
		t.get_viewport().get_texture().get_image().save_png("%s/%s.png" % [folder, name])
		RenderingServer.render_loop_enabled = false


func touch(at: Vector2, finger: int, down: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = finger
	e.position = t.get_viewport().get_screen_transform() * at
	e.pressed = down
	Input.parse_input_event(e)
	Input.flush_buffered_events()


func middle(c: Control) -> Vector2:
	return c.get_global_rect().get_center()


func tap(c: Control) -> void:
	touch(middle(c), 0, true)
	await frames(2)
	touch(middle(c), 0, false)
	await frames(2)


func button(screen: String, image: String) -> Control:
	for b in t.ui._screens[screen].find_children("*", "TextureButton", true, false):
		if b.texture_normal.resource_path.get_file() == image + ".png":
			return b
	return null


func run(test: TestRun, out: String) -> void:
	t = test
	folder = out
	var ui := t.ui
	var main := t.main
	await frames(30)
	check("title is shown", ui.current() == "title")
	await shot("1_title")
	await tap(button("title", "button_howtorace_large"))
	check("how to race opens", ui.current() == "how_to")
	await shot("2_how_to")
	await tap(button("how_to", "button_back"))
	await tap(button("title", "button_setup"))
	check("setup opens", ui.current() == "setup")
	await shot("3_setup")
	await tap(ui._setup.shadows)
	check("shadows can be turned off", not Save.shadows)
	await tap(ui._setup.shadows)
	await tap(button("setup", "button_back"))
	check("back to title", ui.current() == "title")
	await tap(button("title", "button_startgame"))
	check("track selection opens", ui.current() == "select")
	await shot("4_select")
	await tap(button("select", "button_arrow_next"))
	check("arrow shows the next track", ui._select.number.text == "2 of 24")
	var card: Vector2 = middle(ui._select.card)
	for d in [[-1.0, "3 of 24"], [1.0, "2 of 24"]]:
		touch(card, 0, true)
		await frames(2)
		touch(card + Vector2(200.0 * d[0], 0), 0, false)
		await frames(2)
		check("swiping changes track", ui._select.number.text == d[1], ui._select.number.text)
	for i in 14:
		await tap(button("select", "button_arrow_next"))
	await shot("4b_select_locked")
	await tap(button("select", "button_nextrace"))
	check("a locked track does not start", ui.current() == "select" and main.race == null)
	for i in 15:
		await tap(button("select", "button_arrow_prev"))
	await tap(button("select", "button_back"))
	await tap(button("title", "button_garage"))
	check("awards open", ui.current() == "awards")
	await shot("4c_awards")
	await tap(button("awards", "button_back"))
	await tap(button("title", "button_startgame"))
	check("back on the first track", ui._select.number.text == "1 of 24")
	await tap(button("select", "button_nextrace"))
	check("race starts", ui.current() == "hud" and main.state == main.State.COUNTDOWN)
	await frames(60)
	await shot("5_lights")
	while main.state == main.State.COUNTDOWN:
		await frames(1)
	check("the third light starts the race", main.state == main.State.RACING and ui.gas.value == 1.0)
	# two fingers at once: lever and FLIP
	var g: Rect2 = ui.gas.get_global_rect()
	touch(g.position + Vector2(10, 25), 0, true)
	touch(middle(ui.flip_down), 1, true)
	await frames(6)
	check("lever to REVERSE with one finger", ui.gas.value == -1.0, ui.gas.value)
	check("FLIP held with another finger", ui.flip_down.held and main.race.truck.tilt > 0.5, main.race.truck.tilt)
	touch(middle(ui.flip_down), 1, false)
	touch(g.position + Vector2(10, 25), 0, false)
	await frames(12)
	check("FLIP released", not ui.flip_down.held and absf(main.race.truck.tilt) < 0.01)
	check("lever stays where it was left", ui.gas.value == -1.0)
	touch(g.position + Vector2(g.size.x - 10, 25), 0, true)
	touch(g.position + Vector2(g.size.x - 10, 25), 0, false)
	await frames(20)
	check("lever to FULL", ui.gas.value == 1.0)
	# the phone's tilt sensor: turned clockwise, gravity leans to the right of the screen
	for lean in [[5.0, "clockwise lowers the nose", 1.0], [-5.0, "anticlockwise lifts the nose", -1.0]]:
		Input.set_gravity(Vector3(lean[0], -8.0, -2.0))
		await frames(4)
		var v: float = main.race.truck.tilt
		check("tilting the phone %s" % lean[1], signf(v) == lean[2] and absf(v) > 0.4, "%.2f" % v)
	Input.set_gravity(Vector3.ZERO)
	await frames(4)
	# pause
	touch(Vector2(g.get_center().x, 330), 0, true)
	touch(Vector2(g.get_center().x, 330), 0, false)
	await frames(3)
	var x: float = main.race.truck.chassis.global_position.x
	check("tap mid-screen pauses", ui.current() == "pause" and t.get_tree().paused)
	await shot("6_pause")
	await frames(40)
	check("nothing moves while paused", is_equal_approx(x, main.race.truck.chassis.global_position.x))
	await tap(button("pause", "button_continue"))
	check("resume counts down first", t.get_tree().paused and ui._count.text == "3")
	await frames(130)
	check("race goes on after the countdown", not t.get_tree().paused and main.race.truck.chassis.global_position.x != x)
	await stunts(main)
	# drive to the end, trying the styles in turn
	var done := false
	for style in [1, 0, 4, 3]:
		t._style = style
		t.sprint = TestDriver.STYLES[style][1]
		t.driving = true
		var began := Time.get_ticks_msec()
		main.start_race(main.index)
		print("      loading a race takes %d ms here" % (Time.get_ticks_msec() - began))
		var n := 0
		while main.state != main.State.RESULTS and n < 40 * 75:
			await frames(1)
			n += 1
			if n == 40 * 8: # drawing cost, for phone speed
				RenderingServer.render_loop_enabled = true
				await frames(3)
				print("      drawing: %d calls, %d triangles" % [RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
				RenderingServer.render_loop_enabled = false
			if n in [40 * 6, 40 * 14, 40 * 19, 40 * 23, 40 * 36]:
				await shot("7_race_%02d" % (n / 40))
		done = main.state == main.State.RESULTS
		print("      style %d: %s in %.1f s, rival %.1f s, flips %d, bottles %d" % [style, "finished" if done else "not finished", main.race.time, main.race.rival.finish_time, main.race.truck.flips, main.race.truck.nitros])
		if done:
			break
	check("the track can be finished", done)
	check("results are shown", ui.current() == "results")
	var won: bool = main.race.rival.finish_time >= main.race.time
	check("rival time is its own, not the player's", not is_equal_approx(main.race.rival.expected_finish(), main.race.time), main.race.rival.expected_finish())
	check("prize matches the result", Save.money == (25 if won else 0) or t.sprint > 1, "money %d" % Save.money)
	await frames(10)
	await shot("8_results")
	await tap(button("results", "button_continue"))
	check("continue goes back to the track", ui.current() == "select" and main.race == null)
	await frames(5)
	await shot("9_select_after")
	t.driving = false
	print("RESULT: %d failures" % failures)


## Puts the truck in awkward positions and checks that the game deals with them.
func stunts(main: Node) -> void:
	var place := func(up: float, angle: float, spin: float, along := 60.0, launch := 0.0) -> void:
		var tr: Truck = main.race.truck
		var at: Vector3 = main.race.track.start.global_position + Vector3(along, up, 0)
		var xf := Transform3D(Basis(Vector3.BACK, angle), at)
		var bodies := [tr.chassis]
		tr.chassis.global_transform = xf
		for w in tr.wheels:
			var p: Vector2 = tr.spec.wheels[w.axle][0]
			w.body.global_transform = xf * Transform3D(Basis(), Vector3(p.x, p.y, 0))
			bodies.append(w.body)
		for b in bodies:
			b.linear_velocity = Vector3(6, launch, 0)
			b.angular_velocity = Vector3(0, 0, spin)
	t.driving = false
	main.start_race(main.index)
	while main.state == main.State.COUNTDOWN:
		await frames(1)
	var truck: Truck = main.race.truck
	# lands on its roof
	place.call(2.0, PI, 0.0)
	var n := 0
	while n < 40 * 8 and not (truck.chassis.global_basis.y.y > 0.7 and truck.wheels_on_ground == 2 and n > 40):
		await frames(1)
		n += 1
	check("a truck on its roof gets back on its wheels", n < 40 * 8, "%.1f s" % (n / 40.0))
	# full turn in the air
	var flips := truck.flips
	var bottles := truck.nitros
	# Thrown up from the flat road: turning is limited to 1.8 rad/s, so a full turn needs about 4 s.
	place.call(2.0, 0.0, 0.0, 14.0, 27.0)
	Input.set_gravity(Vector3(-9.0, -1.0, 0)) # phone turned right round: nose up, backflip
	n = 0
	while n < 40 * 8 and truck.chassis.global_basis.y.y > -0.85:
		await frames(1)
		n += 1
	while n < 40 * 8 and not (truck.chassis.global_basis.y.y > 0.8):
		await frames(1)
		n += 1
	Input.set_gravity(Vector3(0, -9.8, 0))
	var boosted := false
	while n < 40 * 12 and truck.flips == flips:
		await frames(1)
		n += 1
	boosted = truck.is_boosting()
	check("a backflip gives a Flip Nitro", truck.flips == flips + 1 and truck.nitros > bottles and boosted, "flips %d" % truck.flips)
	await shot("6b_flip_nitro")
	Input.set_gravity(Vector3.ZERO)
	# out of the track
	place.call(-400.0, 0.0, 0.0)
	await frames(6)
	check("falling off the track restarts the race", main.state == main.State.COUNTDOWN and main.race.truck != truck)
