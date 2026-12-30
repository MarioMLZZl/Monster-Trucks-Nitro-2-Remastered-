class_name Fx
extends CPUParticles3D
## Particle effects with the original textures, speeds and lifetimes.

const KINDS := {
	exhaust = {tex = "explosion_FX_smoke", amount = 8, life = 0.5, size = [0.7, 1.5], alpha = [0.09, 0.37, 0.35, 0.24, 0.02], dir = Vector3(-1, 0.25, 0), speed = [1.0, 2.0], spread = 12.0},
	dirt = {tex = "mud_particle_tx", amount = 12, life = 0.7, size = [0.5, 0.6], alpha = [1.0, 1.0, 1.0, 0.7, 0.04], dir = Vector3(-0.3, 1, 0), speed = [10.0, 15.0], spread = 12.0, gravity = -30.0},
	sparks = {tex = "star", amount = 16, life = 0.5, size = [0.6, 1.0], alpha = [0.25, 1.0, 1.0, 0.7, 0.04], dir = Vector3(0, 1, 0), speed = [2.0, 7.0], spread = 80.0},
	water = {tex = "water_particle_tx", amount = 40, life = 0.4, size = [1.0, 1.6], alpha = [0.25, 1.0, 1.0, 0.7, 0.04], dir = Vector3(0, 1, 0.8), speed = [3.0, 8.0], spread = 55.0},
	small_blast = {tex = "explosion_FX", amount = 9, life = 0.9, size = [1.6, 2.2], grow = 3.0, alpha = [1.0, 0.45, 0.15, 0.06, 0.0], dir = Vector3(0, 1, 0), speed = [2.0, 9.0], spread = 180.0, once = true},
	big_blast = {tex = "explosion_FX", amount = 14, life = 1.0, size = [4.0, 5.0], grow = 2.2, alpha = [1.0, 0.8, 0.66, 0.4, 0.0], dir = Vector3(0, 1, 0), speed = [6.0, 24.0], spread = 70.0, once = true},
}
static var _materials := {}


static func make(kind: String) -> Fx:
	var k: Dictionary = KINDS[kind]
	var f := Fx.new()
	f.emitting = false
	f.amount = k.amount
	f.lifetime = k.life
	f.lifetime_randomness = 0.3
	f.local_coords = false
	f.direction = k.dir
	f.spread = k.spread
	f.initial_velocity_min = k.speed[0]
	f.initial_velocity_max = k.speed[1]
	f.gravity = Vector3(0, k.get("gravity", 0.0), 0)
	f.angle_min = 0.0
	f.angle_max = 360.0
	f.scale_amount_min = k.size[0]
	f.scale_amount_max = k.size[1]
	if k.has("grow"):
		var c := Curve.new()
		c.max_value = k.grow
		c.add_point(Vector2(0, 1))
		c.add_point(Vector2(1, k.grow))
		f.scale_amount_curve = c
	var g := Gradient.new()
	g.offsets = [0.0, 0.25, 0.5, 0.75, 1.0]
	g.colors = k.alpha.map(func(a): return Color(1, 1, 1, a))
	f.color_ramp = g
	if k.get("once", false):
		f.one_shot = true
		f.explosiveness = 0.95
	f.mesh = QuadMesh.new()
	f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	f.material_override = material(k.tex)
	f.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	return f


static func material(tex: String) -> StandardMaterial3D:
	if not _materials.has(tex):
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		m.billboard_keep_scale = true
		m.vertex_color_use_as_albedo = true
		m.albedo_texture = load("res://assets/fx/%s.png" % tex)
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		_materials[tex] = m
	return _materials[tex]
