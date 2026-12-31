class_name HeartArt
extends Control
## Coração próprio, com contorno e brilho, usado nas vidas.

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
	var body := Color("#E96B78") if filled else Color("#DED3C6")
	var outline := Color("#B84A5A") if filled else Color("#C9BBAA")
	var r: float = s * 0.225
	var piece := Color(1, 1, 1, 0.93)
	if not filled:
		piece = Color("#F6F1EA")
	# Camada de contorno (coração maior) e preenchimento.
	var pts_outline := PackedVector2Array([
		center + Vector2(-r * 1.82, -r * 0.02),
		center + Vector2(0, r * 1.78),
		center + Vector2(r * 1.82, -r * 0.02),
	])
	draw_circle(center + Vector2(-r * 0.77, -r * 0.30), r * 1.08, outline)
	draw_circle(center + Vector2(r * 0.77, -r * 0.30), r * 1.08, outline)
	draw_colored_polygon(pts_outline, outline)
	var pts_fill := PackedVector2Array([
		center + Vector2(-r * 1.65, -r * 0.04),
		center + Vector2(0, r * 1.58),
		center + Vector2(r * 1.65, -r * 0.04),
	])
	draw_circle(center + Vector2(-r * 0.72, -r * 0.29), r * 0.95, body)
	draw_circle(center + Vector2(r * 0.72, -r * 0.29), r * 0.95, body)
	draw_colored_polygon(pts_fill, body)
	if filled:
		draw_circle(center + Vector2(-r * 0.72, -r * 0.43), r * 0.25, Color(1, 1, 1, 0.50))
		draw_circle(center + Vector2(-r * 0.42, -r * 0.66), r * 0.10, Color(1, 1, 1, 0.42))
	else:
		draw_circle(center + Vector2(-r * 0.72, -r * 0.43), r * 0.20, piece)
