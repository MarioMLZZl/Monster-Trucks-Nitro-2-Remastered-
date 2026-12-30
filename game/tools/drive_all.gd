extends RefCounted
## Races tracks with the test driver and compares with the original recordings.
## godot --headless --fixed-fps 40 --path . -- --test - res://tools/drive_all.gd 0 1 2 ...
## Add "style=N" to try a single driving style, "log" for a trace.

var race: Race
var trace := false
var quick := false


var tree: SceneTree


func run(test: TestRun, _out: String) -> void:
	tree = test.get_tree()
	test.main._close_backdrop()
	var only := -1
	var list: Array[int] = []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("style="): only = int(a.substr(6))
		elif a == "log": trace = true
		elif a == "quick": quick = true # summary only
		elif a.is_valid_int(): list.append(int(a))
	AudioServer.set_bus_mute(0, true)
	for i in list:
		if not quick:
			await rest_check(i)
		var done := false
		var reach := 0.0
		var tries := 0
		var line := ""
		for s in ([only] if only >= 0 else range(TestDriver.STYLES.size())):
			tries += 1
			var r := await drive(i, s)
			reach = maxf(reach, r.reach)
			line = r.text
			if r.done:
				done = true
				break
		print("%2d %-27s %-7s %s  tries %d" % [i + 1, GameData.TRACKS[i][0], GameData.truck(i).name, line if done else "STOPPED at %.0f%%  (%s)" % [reach * 100, line], tries])


func start(i: int, sprint: int) -> void:
	race = Race.new()
	tree.root.add_child(race)
	race.setup(i, sprint)


## Nothing may move or fall before the truck gets there.
func rest_check(i: int) -> void:
	start(i, 1)
	var props := race.track.find_children("*", "RigidBody3D", true, false)
	var at := props.map(func(p): return p.global_position)
	for k in 80: await tree.process_frame
	var moved := []
	for k in props.size():
		if not props[k].freeze and props[k].global_position.distance_to(at[k]) > 0.05:
			moved.append("%s %.2f" % [props[k].name, props[k].global_position.distance_to(at[k])])
	var t := race.truck
	var rec := race.rival.recording
	print("   %-20s props %d, moved on their own %d %s | rest height %.2f, recording %.2f" % [race.scene, props.size(), moved.size(), moved.slice(0, 4), t.chassis.global_position.y, rec[2]])
	race.free()
	await tree.process_frame


func drive(i: int, s: int) -> Dictionary:
	return await drive_with(i, TestDriver.STYLES[s])


func drive_with(i: int, st: Array) -> Dictionary:
	start(i, st[1])
	var fell := [false]
	race.fell.connect(func(): fell[0] = true)
	for k in 40: await tree.process_frame
	race.go()
	var best := -INF
	var best_at := 0.0
	var n := 0
	var vmax := 0.0
	while not race.over and not fell[0] and race.time < 130.0 and race.time - best_at < 9.0:
		var c := TestDriver.steer(race.truck, race.rival, st[0], st[2], st[3])
		race.truck.throttle = c.x
		race.truck.tilt = c.y
		await tree.physics_frame
		await tree.process_frame
		var x := race.truck.chassis.global_position.x
		vmax = maxf(vmax, race.truck.speed)
		if x > best + 0.5:
			best = x
			best_at = race.time
		if race.truck.chassis.global_position.y < race.track.lowest_y - 120.0:
			break
		n += 1
		if trace and n % 20 == 0:
			var at := race.truck.chassis.global_position
			var k := 0
			while k < race.rival.count - 1 and race.rival.recording[k * 4 + 1] < x: k += 1
			print("   t %.1f x %.0f y %.1f v %.0f a %.0f w %d | rec t %.1f y %.1f v %.0f a %.0f" % [race.time, x, at.y, race.truck.speed, rad_to_deg(race.truck.angle()), race.truck.wheels_on_ground, race.rival.recording[k * 4], race.rival.recording[k * 4 + 2], race.rival.sample(at, 0).y, race.rival.recording[k * 4 + 3]])
	var r := {done = race.over, reach = race.track.progress(best), text = "FINISH %5.1f s  recording %5.1f s  vmax %.0f flips %d bottles %d%s" % [race.time, race.rival.duration(), vmax, race.truck.flips, race.truck.nitros, "  FELL" if fell[0] else ""]}
	race.free()
	await tree.process_frame
	return r
