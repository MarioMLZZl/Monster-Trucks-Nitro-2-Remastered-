class_name GasSlider
extends Control
## REVERSE - IDLE - FULL lever. Stays where the finger leaves it, like the original.
## Reads raw touches, so it works together with the FLIP buttons.

const ORANGE := Color(1.0, 0.55, 0.08)

var value := 0.0
var _finger := -1


func _input(e: InputEvent) -> void:
	if not is_visible_in_tree() or get_tree().paused:
		_finger = -1
		return
	if e is InputEventScreenTouch:
		var at := _local(e.position)
		if e.pressed and _finger < 0 and Rect2(Vector2.ZERO, size).grow_individual(30, 34, 30, 60).has_point(at):
			_finger = e.index
			_set_from(at.x)
		elif not e.pressed and e.index == _finger:
			_finger = -1
	elif e is InputEventScreenDrag and e.index == _finger:
		_set_from(_local(e.position).x)


func _local(p: Vector2) -> Vector2:
	return get_global_transform_with_canvas().affine_inverse() * p


func _set_from(x: float) -> void:
	var v := clampf(remap(x, 40, size.x - 40, -1.0, 1.0), -1.0, 1.0)
	if absf(v) < 0.09:
		v = 0.0
	elif absf(v) > 0.9:
		v = signf(v)
	set_value(v)


func set_value(v: float) -> void:
	value = v
	queue_redraw()


func _draw() -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.03, 0.04, 0.06, 0.72)
	box.set_corner_radius_all(int(size.y * 0.5))
	box.set_border_width_all(3)
	box.border_color = Color(0.72, 0.76, 0.82, 0.75)
	draw_style_box(box, Rect2(Vector2.ZERO, size))
	var mid := size.x * 0.5
	var x := remap(value, -1, 1, 40, size.x - 40)
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color(ORANGE, 0.75) if value >= 0.0 else Color(0.35, 0.65, 1.0, 0.7)
	fill.set_corner_radius_all(8)
	if absf(x - mid) > 2.0:
		draw_style_box(fill, Rect2(minf(x, mid), size.y * 0.32, absf(x - mid), size.y * 0.36))
	draw_rect(Rect2(mid - 2, 8, 4, size.y - 16), Color(1, 1, 1, 0.8))
	var c := Vector2(x, size.y * 0.5)
	var r := size.y * 0.62
	draw_circle(c + Vector2(0, 3), r, Color(0, 0, 0, 0.45), true, -1, true)
	draw_circle(c, r, Color(0.80, 0.83, 0.88), true, -1, true)
	draw_circle(c, r - 4, Color(0.09, 0.10, 0.12), true, -1, true)
	draw_circle(c, r * 0.32, ORANGE if value > 0.0 else Color(0.6, 0.65, 0.72), true, -1, true)
