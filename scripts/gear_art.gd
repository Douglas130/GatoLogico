class_name GearArt
extends Control
## Ícone de engrenagem próprio, desenhado por código.

var color: Color = Color("#4A3D33")

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)

func _draw() -> void:
	var s: float = minf(size.x, size.y)
	var c: Vector2 = size * 0.5
	var outer: float = s * 0.34
	var inner: float = s * 0.14
	var teeth := 8
	for i in range(teeth):
		var a: float = TAU * float(i) / float(teeth)
		var tooth := Rect2(c + Vector2(cos(a), sin(a)) * outer - Vector2(s * 0.055, s * 0.075), Vector2(s * 0.11, s * 0.15))
		draw_set_transform(c, a, Vector2.ONE)
		draw_rect(Rect2(Vector2(-s * 0.055, -outer - s * 0.055), Vector2(s * 0.11, s * 0.13)), color, true)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	draw_circle(c, outer, color)
	draw_circle(c, inner, AppTheme.SURFACE)
	draw_circle(c, inner * 0.42, color)
