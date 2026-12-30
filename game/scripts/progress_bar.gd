class_name TrackBar
extends Control
## START - FINISH bar with the two trucks.

var player := 0.0
var rival := 0.0
var player_image: Texture2D
var rival_image: Texture2D
var font: Font


func _draw() -> void:
	var y := size.y - 24.0
	draw_rect(Rect2(3, y + 4, size.x, 16), Color(0, 0, 0, 0.4))
	draw_rect(Rect2(0, y, size.x, 16), Color(0.05, 0.06, 0.09, 0.85))
	var w := size.x * clampf(player, 0, 1)
	draw_rect(Rect2(0, y + 3, w, 10), Color(0.98, 0.52, 0.06))
	draw_rect(Rect2(0, y + 3, w, 3), Color(1, 0.85, 0.35))
	draw_rect(Rect2(0, y, size.x, 2), Color(0.75, 0.82, 0.92, 0.85))
	draw_rect(Rect2(size.x, y - 34, 3, 50), Color(0.85, 0.88, 0.92))
	for i in 4:
		for j in 3:
			draw_rect(Rect2(size.x + 3 + i * 6, y - 34 + j * 6, 6, 6), Color.WHITE if (i + j) % 2 == 0 else Color(0.05, 0.05, 0.06))
	for m in [[rival_image, rival, 0.85], [player_image, player, 1.0]]:
		if m[0]:
			var s := Vector2(72, 72.0 * m[0].get_height() / m[0].get_width()) * float(m[2])
			draw_texture_rect(m[0], Rect2(Vector2(size.x * clampf(m[1], 0, 1) - s.x * 0.5, y + 4 - s.y), s), false)
