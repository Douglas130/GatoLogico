class_name HeartArt
extends Control
## Coração próprio desenhado com formas simples.

var filled: bool = true:
	set(value):
		filled = value
		queue_redraw()

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)
	queue_redraw()

func _draw() -> void:
	var s: float = minf(size.x, size.y)
	if s <= 0.0:
		return
	var center: Vector2 = size * 0.5
	var col := Color("#E86A72") if filled else Color("#DDD2C4")
	var r: float = s * 0.25
	draw_circle(center + Vector2(-r * 0.72, -r * 0.28), r, col)
	draw_circle(center + Vector2(r * 0.72, -r * 0.28), r, col)
	var pts := PackedVector2Array([
		center + Vector2(-r * 1.66, -r * 0.02),
		center + Vector2(0, r * 1.62),
		center + Vector2(r * 1.66, -r * 0.02),
	])
	draw_colored_polygon(pts, col)
	if filled:
		draw_circle(center + Vector2(-r * 0.70, -r * 0.45), r * 0.26, Color(1, 1, 1, 0.38))
