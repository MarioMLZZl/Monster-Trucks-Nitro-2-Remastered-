extends RefCounted
## Pictures of tracks at two points of the original recording, and drawing cost.
##   godot --path . --fixed-fps 40 -- --test <folder> res://tools/pictures.gd 0 1 2 ...

func run(t: TestRun, folder: String) -> void:
	var tree := t.get_tree()
	t.main._close_backdrop()
	t.ui.visible = false
	Save.open_all = true
	for a in OS.get_cmdline_user_args():
		if not a.is_valid_int(): continue
		var i := int(a)
		var began := Time.get_ticks_msec()
		var ms := 0
		var cost := []
		RenderingServer.render_loop_enabled = false
		for n in 3:
			var race := Race.new()
			tree.root.add_child(race)
			race.setup(i, 1)
			ms = Time.get_ticks_msec() - began if n == 0 else ms
			var r := race.rival.recording
			var k := int(race.rival.count * [0.2, 0.45, 0.7][n])
			while k < race.rival.count - 1 and (absf(sin(deg_to_rad(r[k * 4 + 3]))) > 0.55 or cos(deg_to_rad(r[k * 4 + 3])) < 0.0): k += 1
			place(race.truck, Vector3(r[k * 4 + 1], r[k * 4 + 2], race.track.start.global_position.z), r[k * 4 + 3])
			race.rival._apply(r[k * 4] + 0.6)
			race.camera._distance = 15.0
			race.camera.snap()
			for f in 40:
				race.camera._distance = 15.0
				race.camera.follow(0.025)
			race.process_mode = Node.PROCESS_MODE_DISABLED
			RenderingServer.render_loop_enabled = true
			for f in 3: await tree.process_frame
			await RenderingServer.frame_post_draw
			cost.append("%d calls %dk tris" % [RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000])
			t.get_viewport().get_texture().get_image().save_png("%s/t%02d_%d.png" % [folder, i, n])
			RenderingServer.render_loop_enabled = false
			race.free()
			await tree.process_frame
		print("%2d %-28s loads in %4d ms   %s" % [i + 1, GameData.TRACKS[i][0], ms, "  |  ".join(cost)])
	RenderingServer.render_loop_enabled = true


static func place(tk: Truck, at: Vector3, degrees: float) -> void:
	var xf := Transform3D(Basis(Vector3.BACK, deg_to_rad(degrees)), at)
	tk.chassis.global_transform = xf
	tk.chassis.reset_physics_interpolation()
	for w in tk.wheels:
		var p: Vector2 = tk.spec.wheels[w.axle][0]
		w.body.global_transform = xf * Transform3D(Basis(), Vector3(p.x, p.y + TruckSpecs.sag(tk.spec, w.axle), 0))
		w.body.reset_physics_interpolation()
	tk._update_model()
