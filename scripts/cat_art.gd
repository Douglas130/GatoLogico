class_name CatArt
extends Control
## Gato próprio do Gato Lógico, desenhado por código com formas suaves.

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
		draw_circle(center + Vector2(0, s * 0.045), s * 0.40, Color(1, 1, 1, 0.38))
		draw_circle(center + Vector2(0, s * 0.04), s * 0.34, Color(1, 0.91, 0.72, 0.30))
	CatArt.draw_cat(self, center, s * 0.275)

static func _round_line(canvas: CanvasItem, a: Vector2, b: Vector2, color: Color, width: float) -> void:
	canvas.draw_line(a, b, color, width, true)
	canvas.draw_circle(a, width * 0.5, color)
	canvas.draw_circle(b, width * 0.5, color)

static func draw_cat(canvas: CanvasItem, center: Vector2, r: float) -> void:
	var dark := Color("#3F3029")
	var orange := Color("#F4A55A")
	var orange_dark := Color("#D97E3E")
	var cream := Color("#FFF4DF")
	var pink := Color("#F39A96")
	var pink_soft := Color(0.96, 0.55, 0.55, 0.35)
	# Sombra fofa embaixo da cabeça.
	canvas.draw_circle(center + Vector2(0, r * 0.20), r * 0.98, Color(0.20, 0.14, 0.11, 0.13))
	# Orelhas externas (silhueta escura) e internas rosadas.
	var ear_l := PackedVector2Array([
		center + Vector2(-r * 1.00, -r * 0.42),
		center + Vector2(-r * 0.78, -r * 1.44),
		center + Vector2(-r * 0.06, -r * 0.90),
	])
	var ear_r := PackedVector2Array([
		center + Vector2(r * 1.00, -r * 0.42),
		center + Vector2(r * 0.78, -r * 1.44),
		center + Vector2(r * 0.06, -r * 0.90),
	])
	canvas.draw_colored_polygon(ear_l, dark)
	canvas.draw_colored_polygon(ear_r, dark)
	# Cabeça com contorno e preenchimento.
	canvas.draw_circle(center + Vector2(0, r * 0.05), r * 1.10, dark)
	canvas.draw_circle(center + Vector2(0, r * 0.04), r * 0.98, orange)
	# Degradê simples no topo do rosto.
	canvas.draw_circle(center + Vector2(0, -r * 0.18), r * 0.72, Color(1.0, 0.73, 0.43, 0.50))
	# Orelhas internas.
	var inner_l := PackedVector2Array([
		center + Vector2(-r * 0.84, -r * 0.52),
		center + Vector2(-r * 0.70, -r * 1.13),
		center + Vector2(-r * 0.27, -r * 0.78),
	])
	var inner_r := PackedVector2Array([
		center + Vector2(r * 0.84, -r * 0.52),
		center + Vector2(r * 0.70, -r * 1.13),
		center + Vector2(r * 0.27, -r * 0.78),
	])
	canvas.draw_colored_polygon(inner_l, pink)
	canvas.draw_colored_polygon(inner_r, pink)
	# Listras de gato na testa.
	var stripe_w: float = maxf(1.4, r * 0.085)
	_round_line(canvas, center + Vector2(0, -r * 0.82), center + Vector2(0, -r * 0.58), orange_dark, stripe_w)
	_round_line(canvas, center + Vector2(-r * 0.24, -r * 0.76), center + Vector2(-r * 0.20, -r * 0.56), orange_dark, stripe_w * 0.85)
	_round_line(canvas, center + Vector2(r * 0.24, -r * 0.76), center + Vector2(r * 0.20, -r * 0.56), orange_dark, stripe_w * 0.85)
	# Focinho claro e bochechas rosadas.
	canvas.draw_circle(center + Vector2(0, r * 0.36), r * 0.58, cream)
	canvas.draw_circle(center + Vector2(-r * 0.63, r * 0.17), r * 0.19, pink_soft)
	canvas.draw_circle(center + Vector2(r * 0.63, r * 0.17), r * 0.19, pink_soft)
	# Olhos grandes e brilhantes.
	var eye_offset: float = r * 0.38
	var eye_y: float = -r * 0.01
	for side in [-1.0, 1.0]:
		var ec: Vector2 = center + Vector2(side * eye_offset, eye_y)
		canvas.draw_circle(ec, r * 0.19, dark)
		if r > 17.0:
			canvas.draw_circle(ec + Vector2(0, r * 0.02), r * 0.10, Color("#7FA85B"))
			canvas.draw_circle(ec + Vector2(0, r * 0.02), r * 0.055, dark)
		canvas.draw_circle(ec + Vector2(-r * 0.065, -r * 0.075), r * 0.075, Color.WHITE)
		canvas.draw_circle(ec + Vector2(r * 0.055, r * 0.055), r * 0.033, Color(1, 1, 1, 0.75))
	# Nariz.
	var nose := PackedVector2Array([
		center + Vector2(-r * 0.115, r * 0.19),
		center + Vector2(r * 0.115, r * 0.19),
		center + Vector2(0, r * 0.32),
	])
	canvas.draw_colored_polygon(nose, pink)
	canvas.draw_circle(center + Vector2(-r * 0.035, r * 0.225), r * 0.032, Color(1, 1, 1, 0.55))
	# Boquinha em "w" arredondado.
	var mouth_w: float = maxf(1.5, r * 0.075)
	_round_line(canvas, center + Vector2(0, r * 0.32), center + Vector2(0, r * 0.43), dark, mouth_w)
	canvas.draw_arc(center + Vector2(-r * 0.17, r * 0.37), r * 0.18, 0.12, PI - 0.35, 10, dark, mouth_w, true)
	canvas.draw_arc(center + Vector2(r * 0.17, r * 0.37), r * 0.18, 0.35, PI - 0.12, 10, dark, mouth_w, true)
	# Bigodes.
	if r > 10.0:
		var whisker_w: float = maxf(1.15, r * 0.045)
		var whisker_col := Color(0.29, 0.23, 0.19, 0.58)
		for side in [-1.0, 1.0]:
			var base := center + Vector2(side * r * 0.52, r * 0.25)
			_round_line(canvas, base, base + Vector2(side * r * 0.60, -r * 0.12), whisker_col, whisker_w)
			_round_line(canvas, base, base + Vector2(side * r * 0.62, r * 0.04), whisker_col, whisker_w)
			_round_line(canvas, base + Vector2(0, r * 0.06), base + Vector2(side * r * 0.56, r * 0.20), whisker_col, whisker_w * 0.9)
