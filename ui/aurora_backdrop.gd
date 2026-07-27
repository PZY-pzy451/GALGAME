extends Control
class_name AuroraBackdrop

@export var top_color := Color("#111735")
@export var bottom_color := Color("#081025")
@export var accent_color := Color("#6e63d9")
@export var glow_color := Color("#4fd5c2")
@export var variant := 0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)
	queue_redraw()


func _draw() -> void:
	if size.x <= 0.0 or size.y <= 0.0:
		return
	var strips := 24
	for i in range(strips):
		var t := float(i) / float(strips - 1)
		var color := top_color.lerp(bottom_color, t)
		draw_rect(Rect2(0.0, size.y * t, size.x, size.y / strips + 2.0), color)

	var shift := float(variant % 3) * 0.11
	draw_circle(Vector2(size.x * (0.78 - shift), size.y * 0.18), size.y * 0.32, Color(accent_color, 0.12))
	draw_circle(Vector2(size.x * (0.22 + shift), size.y * 0.72), size.y * 0.28, Color(glow_color, 0.08))
	draw_circle(Vector2(size.x * 0.54, size.y * 0.48), size.y * 0.18, Color("#ffbf7b33"))

	for i in range(28):
		var x := fmod(float(i * 337 + variant * 71), max(size.x, 1.0))
		var y := fmod(float(i * 193 + 83), max(size.y, 1.0))
		var radius := 1.5 + float(i % 3)
		draw_circle(Vector2(x, y), radius, Color(0.9, 0.94, 1.0, 0.20 + (i % 4) * 0.05))

	for i in range(6):
		var y := size.y * (0.22 + i * 0.115)
		draw_line(Vector2(size.x * 0.04, y), Vector2(size.x * 0.96, y), Color("#a7c7ff0b"), 1.0)
