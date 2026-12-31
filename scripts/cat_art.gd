class_name CatArt
extends Control
## Gato próprio desenhado por código com formas geométricas simples.

@export var glow: bool = false

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)
	queue_redraw()

func _draw() -> void:
	var s: float = minf(size.x, size.y)
	if s <= 0.0:
		return
	var center: Vector2 = size * 0.5
	if glow:
		draw_circle(center + Vector2(0, s * 0.04), s * 0.39, Color(1, 1, 1, 0.42))
	CatArt.draw_cat(self, center, s * 0.27)

static func draw_cat(canvas: CanvasItem, center: Vector2, r: float) -> void:
	var dark := Color("#4A3D33")
	var orange := Color("#F2A35C")
	var cream := Color("#FFF3DD")
	var pink := Color("#F29B90")
	# Orelhas externas (silhueta escura)
	var ear_l := PackedVector2Array([
		center + Vector2(-r * 1.00, -r * 0.48),
		center + Vector2(-r * 0.76, -r * 1.42),
		center + Vector2(-r * 0.10, -r * 0.88),
	])
	var ear_r := PackedVector2Array([
		center + Vector2(r * 1.00, -r * 0.48),
		center + Vector2(r * 0.76, -r * 1.42),
		center + Vector2(r * 0.10, -r * 0.88),
	])
	canvas.draw_colored_polygon(ear_l, dark)
	canvas.draw_colored_polygon(ear_r, dark)
	# Cabeça externa
	canvas.draw_circle(center + Vector2(0, r * 0.04), r * 1.08, dark)
	# Orelhas internas
	var inner_l := PackedVector2Array([
		center + Vector2(-r * 0.86, -r * 0.52),
		center + Vector2(-r * 0.70, -r * 1.12),
		center + Vector2(-r * 0.28, -r * 0.78),
	])
	var inner_r := PackedVector2Array([
		center + Vector2(r * 0.86, -r * 0.52),
		center + Vector2(r * 0.70, -r * 1.12),
		center + Vector2(r * 0.28, -r * 0.78),
	])
	canvas.draw_colored_polygon(inner_l, pink)
	canvas.draw_colored_polygon(inner_r, pink)
	# Rosto laranja e focinho claro
	canvas.draw_circle(center + Vector2(0, r * 0.04), r * 0.92, orange)
	canvas.draw_circle(center + Vector2(0, r * 0.34), r * 0.56, cream)
	# Olhos
	var eye_offset: float = r * 0.38
	var eye_y: float = r * 0.02
	canvas.draw_circle(center + Vector2(-eye_offset, eye_y), r * 0.15, dark)
	canvas.draw_circle(center + Vector2(eye_offset, eye_y), r * 0.15, dark)
	canvas.draw_circle(center + Vector2(-eye_offset - r * 0.05, eye_y - r * 0.05), r * 0.05, Color.WHITE)
	canvas.draw_circle(center + Vector2(eye_offset - r * 0.05, eye_y - r * 0.05), r * 0.05, Color.WHITE)
	# Nariz
	var nose := PackedVector2Array([
		center + Vector2(-r * 0.10, r * 0.18),
		center + Vector2(r * 0.10, r * 0.18),
		center + Vector2(0, r * 0.30),
	])
	canvas.draw_colored_polygon(nose, pink)
	# Boquinha
	var mouth_w: float = maxf(1.6, r * 0.07)
	canvas.draw_line(center + Vector2(0, r * 0.30), center + Vector2(0, r * 0.42), dark, mouth_w, true)
	canvas.draw_arc(center + Vector2(-r * 0.16, r * 0.36), r * 0.18, 0.15, PI - 0.35, 8, dark, mouth_w, true)
	canvas.draw_arc(center + Vector2(r * 0.16, r * 0.36), r * 0.18, 0.35, PI - 0.15, 8, dark, mouth_w, true)
	# Bigodes
	if r > 11.0:
		var whisker_w: float = maxf(1.2, r * 0.045)
		var whisker_col := Color(0.29, 0.24, 0.20, 0.55)
		for side in [-1.0, 1.0]:
			var base := center + Vector2(side * r * 0.52, r * 0.26)
			canvas.draw_line(base, base + Vector2(side * r * 0.55, -r * 0.10), whisker_col, whisker_w, true)
			canvas.draw_line(base, base + Vector2(side * r * 0.58, r * 0.05), whisker_col, whisker_w, true)
