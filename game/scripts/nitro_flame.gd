class_name NitroFlame
extends Node3D
## Flame behind the truck while the nitro burns.

func _ready() -> void:
	_part(Vector3(-1.2, 0, 0), Vector3(2.7, 0.62, 0.62), Color(1.0, 0.5, 0.08, 0.7))
	_part(Vector3(-0.75, 0, 0), Vector3(1.55, 0.36, 0.36), Color(0.55, 0.8, 1.0, 0.9))


func _part(at: Vector3, size: Vector3, color: Color) -> void:
	var mi := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radial_segments = 16
	s.rings = 8
	mi.mesh = s
	mi.position = at
	mi.scale = size
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.albedo_color = color
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


func _process(_delta: float) -> void:
	scale.x = 1.0 + sin(Time.get_ticks_msec() * 0.055) * 0.18
