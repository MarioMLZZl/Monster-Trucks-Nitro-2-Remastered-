extends SceneTree
## Renders the little side-view trucks of the progress bar.
func _initialize() -> void: go.call_deferred()
func go() -> void:
	for spec in TruckSpecs.ALL:
		for rival in [false, true]:
			var v := SubViewport.new(); v.size = Vector2i(288, 176); v.transparent_bg = true; v.own_world_3d = true; v.msaa_3d = Viewport.MSAA_4X; v.render_target_update_mode = SubViewport.UPDATE_ALWAYS; root.add_child(v)
			var c := Camera3D.new(); c.projection = Camera3D.PROJECTION_ORTHOGONAL; c.size = 4.9; c.position = Vector3(-0.25, -0.15, 12); v.add_child(c)
			var e := WorldEnvironment.new(); e.environment = Environment.new(); e.environment.background_mode = Environment.BG_CLEAR_COLOR; e.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.environment.ambient_light_color = Color.WHITE; e.environment.ambient_light_energy = 0.9; v.add_child(e)
			var l := DirectionalLight3D.new(); l.rotation_degrees = Vector3(-35, 25, 0); l.light_energy = 1.2; v.add_child(l)
			var m: Node3D = load(spec.model).instantiate(); v.add_child(m)
			for i in 5: await process_frame
			var im := v.get_texture().get_image(); im.convert(Image.FORMAT_RGBA8)
			if rival:
				for y in im.get_height():
					for x in im.get_width():
						var p := im.get_pixel(x, y); var g := p.get_luminance(); im.set_pixel(x, y, Color(0.15 + g * 0.5, 0.5 + g * 0.6, 0.8 + g * 0.4, p.a * 0.8))
			im.save_png("res://assets/ui/marker_%s%s.png" % [spec.name.to_lower(), "_rival" if rival else ""])
			v.queue_free()
	quit()
