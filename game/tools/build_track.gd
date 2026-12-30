extends SceneTree
## Converts an original level (tools/original_data) into tracks/<Name>.tscn.
## Run:  godot --headless --path . -s tools/build_track.gd -- ThousandLakes
## The original is mirrored on X, because Godot is right-handed.

const DATA := "res://tools/original_data/"
const NO_GROUND_LAYER := 15 # objects the original did not count as ground

var catalog: Dictionary
var pack: PackedByteArray
var offsets: PackedInt32Array
var meshes := {}
var materials := {}
var surfaces := {}
var objs: Array
var local: Array[Transform3D] = []
var world: Array[Transform3D] = []
var active: Array[bool] = []
var level: Dictionary
var carriers := {} # object -> the moving node it belongs to
var top: Node3D


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	catalog = JSON.parse_string(FileAccess.get_file_as_string(DATA + "catalog.json"))
	pack = FileAccess.get_file_as_bytes(DATA + "meshes.bytes")
	var p := 8
	for i in pack.decode_s32(4):
		offsets.append(p + 4)
		p += 4 + pack.decode_s32(p)
	for d in ["res://tracks/meshes", "res://tracks/materials"]:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(d))
	if args.is_empty() or args[0] == "all":
		args = PackedStringArray(Array(DirAccess.get_files_at(DATA + "Levels")).map(func(f): return f.get_basename()))
	for scene in args:
		build(scene)
	quit()


func v3(a: Array, i := 0) -> Vector3:
	return Vector3(-a[i], a[i + 1], a[i + 2])


func quat(a: Array, i := 0) -> Quaternion:
	return Quaternion(a[i], -a[i + 1], -a[i + 2], a[i + 3]).normalized()


func safe(n: String) -> String:
	return n.validate_node_name().replace(" ", "_").validate_filename()


# ---------- shared resources ----------
func get_mesh(i: int, mats: Array) -> ArrayMesh:
	var key := "%d:%s" % [i, str(mats)]
	if meshes.has(key):
		return meshes[key]
	var q := offsets[i]
	var nl := pack.decode_u16(q)
	q += 2
	var name := pack.slice(q, q + nl).get_string_from_utf8()
	q += nl
	var nv := pack.decode_s32(q)
	var subs := pack.decode_s32(q + 4)
	var flags := pack.decode_s32(q + 8)
	q += 12
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var colors := PackedColorArray()
	for k in nv:
		verts.append(Vector3(-pack.decode_float(q), pack.decode_float(q + 4), pack.decode_float(q + 8)))
		q += 12
	if flags & 1:
		for k in nv:
			normals.append(Vector3(-pack.decode_float(q), pack.decode_float(q + 4), pack.decode_float(q + 8)).normalized())
			q += 12
	if flags & 2:
		for k in nv:
			uvs.append(Vector2(pack.decode_float(q), pack.decode_float(q + 4)))
			q += 8
	else:
		uvs.resize(nv)
	for k in nv:
		if flags & 4:
			colors.append(Color8(pack[q], pack[q + 1], pack[q + 2], pack[q + 3]))
			q += 4
		else:
			colors.append(Color.WHITE)
	var m := ArrayMesh.new()
	var need_normals := normals.is_empty()
	for s in subs:
		var c := pack.decode_s32(q)
		q += 4
		var idx := PackedInt32Array()
		for k in c:
			idx.append(pack.decode_u16(q))
			q += 2
		if idx.is_empty():
			continue
		if need_normals:
			normals.resize(nv)
			for t in range(0, c, 3):
				var n := (verts[idx[t + 2]] - verts[idx[t]]).cross(verts[idx[t + 1]] - verts[idx[t]])
				for k in 3:
					normals[idx[t + k]] += n
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = verts
		var nn := PackedVector3Array()
		for n in normals:
			nn.append(n.normalized() if n.length_squared() > 0.0 else Vector3.UP)
		a[Mesh.ARRAY_NORMAL] = nn
		a[Mesh.ARRAY_TEX_UV] = uvs
		a[Mesh.ARRAY_COLOR] = colors
		a[Mesh.ARRAY_INDEX] = idx
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		m.surface_set_material(m.get_surface_count() - 1, get_material(int(mats[mini(s, mats.size() - 1)])))
	m.resource_name = name
	var path := "res://tracks/meshes/%s_%d" % [safe(name), i]
	for x in mats:
		path += "_%d" % int(x)
	path += ".res"
	ResourceSaver.save(m, path, ResourceSaver.FLAG_COMPRESS)
	m.take_over_path(path)
	meshes[key] = m
	return m


func get_material(i: int) -> Material:
	if materials.has(i):
		return materials[i]
	var d: Dictionary = catalog.mats[i]
	var s: String = d.s
	var kind := "lit"
	if s == "iPhone Vertex Colored":
		kind = "baked"
	elif s == "iPhone Transparent Vertex Color":
		kind = "baked_transparent"
	elif s.begins_with("AlphaTest-"):
		kind = "lit_cutout"
	elif s.begins_with("Alpha-"):
		kind = "lit_transparent"
	if int(d.t) >= 0 and catalog.tex[int(d.t)].k == "water_tile":
		kind = "water"
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/%s.gdshader" % kind)
	if int(d.t) >= 0:
		m.set_shader_parameter("albedo_tex", load("res://assets/textures/%s.png" % catalog.tex[int(d.t)].k))
	m.set_shader_parameter("tint", Vector4(d.c[0], d.c[1], d.c[2], d.c[3]))
	m.set_shader_parameter("uv_st", Vector4(d.st[0], d.st[1], d.st[2], d.st[3]))
	if kind.begins_with("lit"):
		m.set_shader_parameter("emit", Vector4(d.e[0], d.e[1], d.e[2], 0))
	if kind == "lit_cutout":
		m.set_shader_parameter("cutoff", clampf(d.cut, 0.05, 0.95))
	m.resource_name = d.n
	var path := "res://tracks/materials/%s_%d.tres" % [safe(d.n), i]
	ResourceSaver.save(m, path)
	m.take_over_path(path)
	materials[i] = m
	return m


func surface(i: int) -> PhysicsMaterial:
	if surfaces.has(i):
		return surfaces[i]
	var m := PhysicsMaterial.new()
	surfaces[i] = m
	m.friction = 0.6
	if i >= 0:
		m.friction = catalog.pmats[i].df
		m.bounce = catalog.pmats[i].b
		m.resource_name = catalog.pmats[i].n
	return m


# ---------- scene ----------
func add(parent: Node, n: Node, name: String) -> Node:
	n.name = safe(name)
	parent.add_child(n, true)
	n.owner = top
	return n


func group(name: String) -> Node3D:
	return add(top, Node3D.new(), name) as Node3D


func build(scene: String) -> void:
	level = JSON.parse_string(FileAccess.get_file_as_string(DATA + "Levels/%s.json" % scene))
	objs = level.objs
	local.clear(); world.clear(); active.clear(); carriers.clear()
	for o in objs:
		var t: Array = o.t
		var b := Basis(quat(t, 3)).scaled_local(Vector3(t[7], t[8], t[9]))
		var l := Transform3D(b, v3(t))
		var p := int(o.p)
		local.append(l)
		world.append(l if p < 0 else world[p] * l)
		active.append(int(o.a) != 0 and (p < 0 or active[p]))

	top = Node3D.new()
	top.name = scene
	top.set_script(load("res://scripts/track.gd"))
	environment()
	checkpoints()
	var bottle := bottle_nodes()
	movers()
	props()
	scenery(bottle)
	colliders()
	hinges()
	triggers()
	for s in level.spot:
		if not top.has_node("CameraSpots"):
			group("CameraSpots")
		var c := add(top.get_node("CameraSpots"), Marker3D.new(), "Spot") as Marker3D
		c.set_script(load("res://scripts/camera_spot.gd"))
		c.position = world[int(s.o)].origin
		c.set("radius", s.r); c.set("pulls_camera", int(s.cp) != 0)
		c.set("use_height", int(s.uy) != 0); c.set("power", s.pw)
	for w in level.water:
		top.set("has_water", true)
		top.set("water_y", world[int(w)].origin.y)
	var ps := PackedScene.new()
	ps.pack(top)
	var path := "res://tracks/%s.tscn" % scene
	print(path, " ", error_string(ResourceSaver.save(ps, path)), "  meshes ", meshes.size(), " materials ", materials.size())
	top.free()


func environment() -> void:
	var sun := DirectionalLight3D.new()
	add(top, sun, "Sun")
	var color := Color.WHITE
	var strength := 0.8
	for l in level.lights:
		if int(l.type) == 1:
			color = Color(l.c[0], l.c[1], l.c[2])
			strength = l.i
			# Unity lights shine along +Z, Godot's along -Z.
			sun.basis = world[int(l.o)].basis.orthonormalized() * Basis(Vector3.UP, PI)
	sun.light_color = Color.WHITE.lerp(color, 0.6)
	sun.light_energy = clampf(1.3 * strength / 0.8, 1.0, 1.7)
	sun.shadow_enabled = true
	sun.shadow_bias = 0.06
	sun.shadow_normal_bias = 1.2
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 75.0
	top.set("sun_color", color)
	top.set("sun_strength", strength)
	top.set("ambient", Color(level.amb[0], level.amb[1], level.amb[2]))

	var env := Environment.new()
	var sm := ShaderMaterial.new()
	sm.shader = load("res://shaders/sky.gdshader")
	var mask := 0
	var names := ["face_front", "face_back", "face_left", "face_right", "face_up", "face_down"]
	for i in 6:
		var t := int(level.sky[i])
		if t >= 0:
			mask |= 1 << i
			sm.set_shader_parameter(names[i], load("res://assets/textures/%s.png" % catalog.tex[t].k))
	sm.set_shader_parameter("face_mask", mask)
	sm.set_shader_parameter("tint", Vector4(level.skyTint[0], level.skyTint[1], level.skyTint[2], 1))
	sm.set_shader_parameter("empty_color", Vector4(level.bg[0], level.bg[1], level.bg[2], 1))
	var sky := Sky.new()
	sky.sky_material = sm
	env.sky = sky
	env.background_mode = Environment.BG_SKY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.80, 0.86, 1.0)
	env.ambient_light_energy = 0.75
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	var we := WorldEnvironment.new()
	we.environment = env
	add(top, we, "Environment")


func checkpoints() -> void:
	var ids: Array = level.cps if level.cps.size() >= 2 and int(level.cps[0]) >= 0 else level.check.duplicate()
	if ids == level.check:
		ids.sort_custom(func(a, b): return objs[int(a)].n < objs[int(b)].n)
	(add(top, Marker3D.new(), "Start") as Node3D).position = world[int(ids[0])].origin
	var last := int(ids[-1])
	(add(top, Marker3D.new(), "Finish") as Node3D).position = world[last].origin
	for b in level.box:
		if int(b.o) == last:
			top.set("finish_half_width", absf(b.s[0]) * 0.5 * world[last].basis.x.length())


## Each bottle becomes a node with its own meshes and the original animations.
func bottle_nodes() -> Dictionary:
	var owner_of := {}
	if level.item.is_empty():
		return owner_of
	var parent := group("Nitro")
	var lib := AnimationLibrary.new()
	var clips: Array = JSON.parse_string(FileAccess.get_file_as_string(DATA + "clips.json")).clips
	for name in ["idle", "get"]:
		for c in clips:
			if c.n == name:
				lib.add_animation(name, bake_clip(c, name == "idle"))
	var lib_path := "res://tracks/nitro_animations.res"
	ResourceSaver.save(lib, lib_path)
	lib.take_over_path(lib_path)
	for it in level.item:
		var o := int(it.o)
		var n := add(parent, Node3D.new(), "NitroBottle") as Node3D
		n.set_script(load("res://scripts/nitro_bottle.gd"))
		n.transform = world[o]
		n.set("radius", it.r); n.set("comes_back", int(it.re) != 0); n.set("back_after", it.rt)
		owner_of[o] = n
		for i in range(o + 1, objs.size()):
			var p := int(objs[i].p)
			if owner_of.has(p) and not level.item.any(func(x): return int(x.o) == i):
				var c := add(owner_of[p], Node3D.new(), objs[i].n) as Node3D
				c.transform = local[i]
				owner_of[i] = c
		if int(it.an) >= 0 and int(it.run) != 0:
			var ap := AnimationPlayer.new()
			add(n, ap, "AnimationPlayer")
			ap.root_node = ap.get_path_to(owner_of.get(int(it.an), n))
			ap.add_animation_library("nitro", lib)
	return owner_of


func bake_clip(c: Dictionary, loop: bool) -> Animation:
	const FPS := 30.0
	var a := Animation.new()
	var length := 0.0
	for tr in c.tr:
		var n := 4 if int(tr.t) == 0 else 3
		if tr.k.size() >= 1 + 3 * n:
			length = maxf(length, tr.k[tr.k.size() - (1 + 3 * n)])
	a.length = length
	a.loop_mode = Animation.LOOP_LINEAR if loop else Animation.LOOP_NONE
	for tr in c.tr:
		var type := int(tr.t)
		var n := 4 if type == 0 else 3
		var stride := 1 + 3 * n
		var k: Array = tr.k
		if k.size() < stride:
			continue
		var id := a.add_track([Animation.TYPE_ROTATION_3D, Animation.TYPE_POSITION_3D, Animation.TYPE_SCALE_3D][type])
		a.track_set_path(id, NodePath(safe(tr.p) if tr.p != "" else "."))
		var steps := maxi(1, ceili(length * FPS))
		for f in steps + 1:
			var t := length * f / steps
			var v := hermite(k, n, stride, t)
			match type:
				0: a.rotation_track_insert_key(id, t, quat(v))
				1: a.position_track_insert_key(id, t, v3(v))
				2: a.scale_track_insert_key(id, t, Vector3(v[0], v[1], v[2]))
	return a


func hermite(k: Array, n: int, stride: int, t: float) -> Array:
	var count := k.size() / stride
	var i := 0
	while i < count - 1 and k[(i + 1) * stride] <= t:
		i += 1
	var a := i * stride
	var b: int = mini(count - 1, i + 1) * stride
	var dt: float = k[b] - k[a]
	var u := clampf((t - k[a]) / dt, 0, 1) if dt > 1e-5 else 0.0
	var out := []
	for c in n:
		var v0: float = k[a + 1 + c]
		var v1: float = k[b + 1 + c]
		var m0: float = k[a + 1 + 2 * n + c] * dt
		var m1: float = k[b + 1 + n + c] * dt
		out.append((2 * u * u * u - 3 * u * u + 1) * v0 + (u * u * u - 2 * u * u + u) * m0 + (-2 * u * u * u + 3 * u * u) * v1 + (u * u * u - u * u) * m1)
	return out


# ---------- things that move ----------
func carrier(o: int) -> PhysicsBody3D:
	while o >= 0:
		if carriers.has(o):
			return carriers[o]
		o = int(objs[o].p)
	return null


func has_collider(o: int) -> bool:
	for k in ["box", "sph", "cap", "mcol"]:
		for c in level[k]:
			var i := int(c.o)
			while i >= 0:
				if i == o:
					return true
				i = int(objs[i].p)
	return false


## Kept without scale, which physics bodies do not support.
func place(n: Node3D, o: int) -> void:
	n.transform = Transform3D(world[o].basis.orthonormalized(), world[o].origin)
	if world[o].basis.determinant() < 0:
		n.transform.basis = Basis()


func movers() -> void:
	for m in level.mover:
		var o := int(m.o)
		if not active[o] or v3(m.v) == Vector3.ZERO:
			continue
		if not top.has_node("Movers"):
			group("Movers")
		var n := AnimatableBody3D.new()
		add(top.get_node("Movers"), n, objs[o].n)
		n.set_script(load("res://scripts/mover.gd"))
		place(n, o)
		n.set("velocity", v3(m.v) * 40.0) # the original moved it once per 1/40 s
		n.set("duration", m.mx)
		n.set_meta("source", o)
		carriers[o] = n


func props() -> void:
	for b in level.body:
		var o := int(b.o)
		if not active[o] or carriers.has(o) or not has_collider(o):
			continue
		if not top.has_node("Props"):
			group("Props")
		var n := RigidBody3D.new()
		add(top.get_node("Props"), n, objs[o].n)
		n.set_script(load("res://scripts/prop.gd"))
		place(n, o)
		n.mass = maxf(0.001, b.m)
		n.linear_damp = b.d
		n.angular_damp = b.ad
		n.gravity_scale = 1.0 if int(b.g) != 0 else 0.0
		n.freeze = int(b.k) != 0
		n.lock_rotation = int(b.fr) != 0
		n.sleeping = true
		n.collision_mask = 3 # ground, other props and the truck: one-way settings would make it immovable
		if int(objs[o].L) == NO_GROUND_LAYER:
			n.add_to_group("not_ground", true)
		carriers[o] = n
	for l in level.lck:
		var n := carriers.get(int(l.o)) as RigidBody3D
		if n:
			var keys := ["axis_lock_linear_x", "axis_lock_linear_y", "axis_lock_linear_z", "axis_lock_angular_x", "axis_lock_angular_y", "axis_lock_angular_z"]
			for i in 6:
				if int(l.f[i]) != 0:
					n.set(keys[i], true)
	for c in level.com:
		var n := carriers.get(int(c.o)) as RigidBody3D
		if n:
			n.center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
			n.center_of_mass = v3(c.c)
	for h in level.hit:
		var n := carriers.get(int(h.o)) as RigidBody3D
		if n:
			n.set("hit_sounds", PackedStringArray(h.s))
			n.set("hit_volume", h.m)
	for i in level.imp:
		var n := carriers.get(int(i.o)) as RigidBody3D
		if n:
			n.set("explodes", true)
			n.set("kick", v3(i.s))
			n.set("random_kick", Vector3(i.r[0], i.r[1], i.r[2]))
			n.set("kick_strength", i.m)


func hinges() -> void:
	for h in level.hinge:
		var n := carriers.get(int(h.o)) as PhysicsBody3D
		if n == null:
			continue
		var j := HingeJoint3D.new()
		add(top.get_node("Props"), j, "Hinge")
		var t := world[int(h.o)]
		var axis := (t.basis * v3(h.ax)).normalized()
		var side := axis.cross(Vector3.UP)
		if side.length() < 0.01:
			side = axis.cross(Vector3.RIGHT)
		side = side.normalized()
		j.transform = Transform3D(Basis(side, axis.cross(side).normalized(), axis), t * v3(h.an))
		j.node_a = j.get_path_to(n)
		if int(h.b) >= 0 and carriers.has(int(h.b)):
			j.node_b = j.get_path_to(carriers[int(h.b)])
		elif n is RigidBody3D:
			# Hung on the scenery: it must not jam against the pieces at its own hinge.
			var skip: Array[NodePath] = []
			for b: StaticBody3D in top.get_node("Collision").get_children():
				var box := (b.get_child(0) as CollisionShape3D).shape as BoxShape3D
				if box:
					var p := (b.transform * (b.get_child(0) as Node3D).transform).affine_inverse() * j.position
					if AABB(-box.size * 0.5, box.size).grow(0.35).has_point(p):
						skip.append(n.get_path_to(b))
			n.set("passes_through", skip)
			if not skip.is_empty():
				print("   ", objs[int(h.o)].n, " passes through ", skip)


func triggers() -> void:
	var make := func(o: int, kind: int, radius: float, back: bool, after: float) -> Node3D:
		if not top.has_node("Triggers"):
			group("Triggers")
		var n := Marker3D.new()
		add(top.get_node("Triggers"), n, objs[o].n)
		n.set_script(load("res://scripts/touch_trigger.gd"))
		n.position = world[o].origin
		n.set("kind", kind); n.set("radius", radius)
		n.set("comes_back", back); n.set("back_after", after)
		return n
	for e in level.expl:
		if active[int(e.o)]:
			make.call(int(e.o), 1 if int(e.i) != 0 else 0, e.r, int(e.re) != 0, e.rt)
	for f in level.fail:
		make.call(int(f.o), 2, f.r, false, 0.0)
	for m in level.mover:
		if not carriers.has(int(m.o)):
			continue
		for a in m.act:
			var o := int(a)
			var radius := 0.0
			for t in level.trig:
				if int(t.o) == o:
					radius = t.r
			for s in level.sph:
				if int(s.o) == o and int(s.tr) != 0:
					radius = s.r * world[o].basis.get_scale().x
			if o < 0 or radius <= 0.0:
				continue
			var n: Node3D = make.call(o, 3, radius, false, 0.0)
			var target: Array[NodePath] = [n.get_path_to(carriers[int(m.o)])]
			n.set("starts", target)


func scenery(bottle: Dictionary) -> void:
	var parent := group("Scenery")
	for r in level.rend:
		var o := int(r.o)
		if int(r.en) == 0 or not active[o] or r.m.is_empty() or int(r.m[0]) < 0:
			continue
		var mi := MeshInstance3D.new()
		mi.mesh = get_mesh(int(r.mesh), r.m)
		var baked: bool = catalog.mats[int(r.m[0])].s.contains("Vertex Color")
		var glassy: bool = catalog.mats[int(r.m[0])].s.contains("Transparent") or catalog.mats[int(r.m[0])].s.begins_with("Alpha-")
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if baked or glassy else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		var c := carrier(o)
		if bottle.has(o):
			add(bottle[o], mi, "Mesh")
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		elif c:
			add(c, mi, objs[o].n)
			mi.transform = c.transform.affine_inverse() * world[o]
		else:
			add(parent, mi, objs[o].n)
			mi.transform = world[o]
			mi.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


# ---------- collisions ----------
func colliders() -> void:
	var low := INF
	for m in level.mcol:
		low = minf(low, world[int(m.o)].origin.y)
	top.set("lowest_y", low if low < INF else 0.0)
	var parent := group("Collision")
	# One body per piece of ground: the truck reacts to rolling from one to the next.
	var get_body := func(o: int, mat: int) -> PhysicsBody3D:
		var c := carrier(o)
		if c:
			if c.physics_material_override == null:
				c.physics_material_override = surface(mat)
			return c
		var b := StaticBody3D.new()
		b.physics_material_override = surface(mat)
		add(parent, b, objs[o].n)
		if int(objs[o].L) == NO_GROUND_LAYER:
			b.add_to_group("not_ground", true)
		return b
	var put := func(o: int, mat: int, shape: Shape3D, t: Transform3D) -> void:
		var cs := CollisionShape3D.new()
		cs.shape = shape
		var b: PhysicsBody3D = get_body.call(o, mat)
		if not carrier(o):
			b.transform = t
		add(b, cs, "Shape")
		cs.transform = b.transform.affine_inverse() * t
	for b in level.box:
		var o := int(b.o)
		if int(b.tr) != 0 or not active[o]:
			continue
		var size := Vector3(absf(b.s[0]), absf(b.s[1]), absf(b.s[2]))
		var t := world[o]
		var c := t * v3(b.c)
		var s := t.basis.get_scale().abs()
		var x := t.basis.x.normalized(); var y := t.basis.y.normalized(); var z := t.basis.z.normalized()
		if absf(x.dot(y)) + absf(y.dot(z)) + absf(x.dot(z)) < 0.01:
			var box := BoxShape3D.new()
			box.size = (size * s).max(Vector3.ONE * 0.02)
			put.call(o, int(b.mat), box, Transform3D(t.basis.orthonormalized(), c))
		else: # sheared by its parents: use the eight corners
			var hull := ConvexPolygonShape3D.new()
			var pts := PackedVector3Array()
			for i in 8:
				pts.append(t.basis * (size * 0.5 * Vector3(1 if i & 1 else -1, 1 if i & 2 else -1, 1 if i & 4 else -1)))
			hull.points = pts
			put.call(o, int(b.mat), hull, Transform3D(Basis(), c))
	for b in level.cap:
		var o := int(b.o)
		if int(b.tr) != 0 or not active[o]:
			continue
		var cap := CapsuleShape3D.new()
		var s := world[o].basis.get_scale().abs()
		var axis := int(b.d)
		cap.radius = b.r * maxf(s[(axis + 1) % 3], s[(axis + 2) % 3])
		cap.height = maxf(b.h * s[axis], cap.radius * 2.0)
		var turn := Basis()
		if axis == 0:
			turn = Basis(Vector3.BACK, PI * 0.5)
		elif axis == 2:
			turn = Basis(Vector3.RIGHT, PI * 0.5)
		put.call(o, int(b.mat), cap, Transform3D(world[o].basis.orthonormalized() * turn, world[o] * v3(b.c)))
	for b in level.sph:
		var o := int(b.o)
		if int(b.tr) != 0 or not active[o]:
			continue
		var sp := SphereShape3D.new()
		var s := world[o].basis.get_scale().abs()
		sp.radius = b.r * maxf(s.x, maxf(s.y, s.z))
		put.call(o, int(b.mat), sp, Transform3D(Basis(), world[o] * v3(b.c)))
	for m in level.mcol:
		var o := int(m.o)
		if not active[o]:
			continue
		var mesh := get_mesh(int(m.mesh), [0])
		var tri := ConcavePolygonShape3D.new()
		var faces := mesh.get_faces()
		var b := world[o].basis
		for i in faces.size():
			faces[i] = b * faces[i]
		if b.determinant() < 0:
			for i in range(0, faces.size(), 3):
				var tmp := faces[i]; faces[i] = faces[i + 1]; faces[i + 1] = tmp
		tri.set_faces(faces)
		put.call(o, int(m.mat), tri, Transform3D(Basis(), world[o].origin))
