class_name HoldButton
extends Control
## Button that acts while a finger is on it. Each finger is tracked separately.

var text := ""
var font: Font
var held := false
var _finger := -1


func _input(e: InputEvent) -> void:
	if not is_visible_in_tree() or get_tree().paused:
		_release()
		return
	if e is InputEventScreenTouch or e is InputEventScreenDrag:
		var at: Vector2 = get_global_transform_with_canvas().affine_inverse() * e.position
		var inside := Rect2(Vector2.ZERO, size).grow(18).has_point(at)
		if e is InputEventScreenTouch and e.pressed and inside and _finger < 0:
			_finger = e.index
			held = true
			queue_redraw()
		elif e.index == _finger and ((e is InputEventScreenTouch and not e.pressed) or not inside):
			_release()


func _release() -> void:
	if held or _finger >= 0:
		held = false
		_finger = -1
		queue_redraw()


func _draw() -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = Color(1.0, 0.55, 0.08, 0.8) if held else Color(0.03, 0.04, 0.06, 0.62)
	box.set_corner_radius_all(18)
	box.set_border_width_all(3)
	box.border_color = Color(0.72, 0.76, 0.82, 0.75)
	draw_style_box(box, Rect2(Vector2.ZERO, size))
	var s := 38
	draw_string(font, Vector2(0, size.y * 0.5 + s * 0.36), text, HORIZONTAL_ALIGNMENT_CENTER, size.x, s)
