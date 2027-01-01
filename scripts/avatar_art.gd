class_name AvatarArt
extends Control
## Avatares de bichinhos próprios do Gato Lógico, desenhados por código,
## com molduras coloridas. Nada de imagens de terceiros.

const ANIMALS := ["cat", "dog", "rabbit", "owl", "fox", "panda"]
const ANIMAL_NAMES := {
	"cat": "Gato",
	"dog": "Cachorro",
	"rabbit": "Coelho",
	"owl": "Coruja",
	"fox": "Raposa",
	"panda": "Panda",
}
const FRAMES := ["teal", "orange", "pink", "purple", "blue", "green"]
const FRAME_COLORS := {
	"teal": Color("#2A8C8C"),
	"orange": Color("#E8875A"),
	"pink": Color("#E58AA0"),
	"purple": Color("#8B74C9"),
	"blue": Color("#5B8FD6"),
	"green": Color("#5FA86B"),
}
const BACKGROUND_COLORS := [
	Color("#FFF8EC"),
	Color("#F0F8FF"),
	Color("#FFF8E1"),
	Color("#E8F5E9"),
	Color("#E3F2FD"),
	Color("#F3E5F5"),
]

var animal: String = "cat":
	set(value):
		animal = value if ANIMALS.has(value) else "cat"
		queue_redraw()
var frame: String = "teal":
	set(value):
		frame = value if FRAMES.has(value) else "teal"
		queue_redraw()
var show_ring: bool = true
var background: String = "default":
	set(value):
		background = value if BACKGROUND_COLORS.has(value) else "default"
		queue_redraw()
var background: String = "default":
	set(value):
		background = value if BACKGROUND_COLORS.has(value) else "default"
		queue_redraw()

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)
	queue_redraw()

func _draw() -> void:
	var s: float = minf(size.x, size.y)
	if s <= 2.0:
		return
	var center: Vector2 = size * 0.5
	var radius: float = s * 0.46
	# Cor de fundo selecionada.
	var bg_color: Color = Color("#FFF8EC")
	if background != "default" and BACKGROUND_COLORS.has(background):
		bg_color = BACKGROUND_COLORS[background]
	# Sombra e fundo circular.
	draw_circle(center + Vector2(0, s * 0.025), radius * 1.02, Color(0.25, 0.18, 0.12, 0.14))
	draw_circle(center, radius, bg_color)
	_draw_animal(center, radius * 0.78)
	if show_ring:
		var ring_color: Color = FRAME_COLORS.get(frame, FRAME_COLORS["teal"])
		draw_arc(center, radius - s * 0.012, 0.0, TAU, 48, ring_color, maxf(3.0, s * 0.055), true)
		draw_arc(center, radius - s * 0.055, -PI * 0.85, -PI * 0.25, 24, Color(1, 1, 1, 0.55), maxf(1.5, s * 0.018), true)

func _draw_animal(c: Vector2, r: float) -> void:
	match animal:
		"cat": _cat(c, r)
		"dog": _dog(c, r)
		"rabbit": _rabbit(c, r)
		"owl": _owl(c, r)
		"fox": _fox(c, r)
		"panda": _panda(c, r)

func _eye(c: Vector2, r: float, dx: float, dy: float, eye_r: float = 0.10) -> void:
	draw_circle(c + Vector2(-r * dx, r * dy), r * eye_r, Color("#332820"))
	draw_circle(c + Vector2(r * dx, r * dy), r * eye_r, Color("#332820"))
	draw_circle(c + Vector2(-r * dx - r * 0.025, r * dy - r * 0.03), r * eye_r * 0.32, Color.WHITE)
	draw_circle(c + Vector2(r * dx - r * 0.025, r * dy - r * 0.03), r * eye_r * 0.32, Color.WHITE)

func _blush(c: Vector2, r: float, dx: float = 0.42, dy: float = 0.20) -> void:
	draw_circle(c + Vector2(-r * dx, r * dy), r * 0.10, Color(0.95, 0.55, 0.55, 0.35))
	draw_circle(c + Vector2(r * dx, r * dy), r * 0.10, Color(0.95, 0.55, 0.55, 0.35))

func _cat(c: Vector2, r: float) -> void:
	var fur := Color("#F2A45C")
	var dark := Color("#4A3328")
	var ear_l := PackedVector2Array([c + Vector2(-r * 0.78, -r * 0.42), c + Vector2(-r * 0.62, -r * 1.02), c + Vector2(-r * 0.18, -r * 0.66)])
	var ear_r := PackedVector2Array([c + Vector2(r * 0.78, -r * 0.42), c + Vector2(r * 0.62, -r * 1.02), c + Vector2(r * 0.18, -r * 0.66)])
	draw_colored_polygon(ear_l, fur); draw_colored_polygon(ear_r, fur)
	draw_circle(c, r * 0.78, fur)
	draw_colored_polygon(PackedVector2Array([c + Vector2(-r * 0.62, -r * 0.50), c + Vector2(-r * 0.57, -r * 0.84), c + Vector2(-r * 0.32, -r * 0.62)]), Color("#F3A0A0"))
	draw_colored_polygon(PackedVector2Array([c + Vector2(r * 0.62, -r * 0.50), c + Vector2(r * 0.57, -r * 0.84), c + Vector2(r * 0.32, -r * 0.62)]), Color("#F3A0A0"))
	_eye(c, r, 0.30, -0.05)
	_blush(c, r)
	draw_colored_polygon(PackedVector2Array([c + Vector2(-r * 0.08, r * 0.18), c + Vector2(r * 0.08, r * 0.18), c + Vector2(0, r * 0.28)]), Color("#D96C6C"))
	draw_arc(c + Vector2(0, r * 0.25), r * 0.16, 0.15 * PI, 0.85 * PI, 12, dark, r * 0.045, true)
	draw_line(c + Vector2(-r * 0.42, r * 0.18), c + Vector2(-r * 0.78, r * 0.10), dark, r * 0.025, true)
	draw_line(c + Vector2(r * 0.42, r * 0.18), c + Vector2(r * 0.78, r * 0.10), dark, r * 0.025, true)

func _dog(c: Vector2, r: float) -> void:
	var fur := Color("#C98B52")
	var ear := Color("#8A5A36")
	draw_circle(c + Vector2(-r * 0.62, -r * 0.10), r * 0.30, ear)
	draw_circle(c + Vector2(r * 0.62, -r * 0.10), r * 0.30, ear)
	draw_circle(c, r * 0.76, fur)
	_draw_oval(c + Vector2(0, r * 0.28), Vector2(r * 0.42, r * 0.30), Color("#F6E2C4"))
	_eye(c, r, 0.28, -0.10)
	draw_circle(c + Vector2(0, r * 0.18), r * 0.11, Color("#3A2A22"))
	draw_arc(c + Vector2(0, r * 0.24), r * 0.18, 0.15 * PI, 0.85 * PI, 12, Color("#3A2A22"), r * 0.045, true)
	_blush(c, r, 0.48, 0.18)

func _rabbit(c: Vector2, r: float) -> void:
	var fur := Color("#F2EFE9")
	var edge := Color("#D8D0C4")
	for sx in [-1.0, 1.0]:
		var ear_center := c + Vector2(sx * r * 0.28, -r * 0.78)
		_draw_oval(ear_center, Vector2(r * 0.18, r * 0.52), fur)
		draw_arc(ear_center, r * 0.18, 0, TAU, 24, edge, r * 0.03, true)
		_draw_oval(ear_center + Vector2(0, r * 0.04), Vector2(r * 0.08, r * 0.32), Color("#F3B7C0"))
	draw_circle(c + Vector2(0, r * 0.05), r * 0.72, fur)
	_eye(c, r, 0.28, -0.02)
	_blush(c, r)
	draw_colored_polygon(PackedVector2Array([c + Vector2(-r * 0.07, r * 0.20), c + Vector2(r * 0.07, r * 0.20), c + Vector2(0, r * 0.29)]), Color("#E58AA0"))
	draw_arc(c + Vector2(0, r * 0.27), r * 0.14, 0.15 * PI, 0.85 * PI, 12, Color("#6B5B50"), r * 0.04, true)

func _owl(c: Vector2, r: float) -> void:
	var body := Color("#8B74C9")
	var belly := Color("#E7DFF8")
	draw_colored_polygon(PackedVector2Array([c + Vector2(-r * 0.62, -r * 0.45), c + Vector2(-r * 0.30, -r * 0.82), c + Vector2(0, -r * 0.55), c + Vector2(r * 0.30, -r * 0.82), c + Vector2(r * 0.62, -r * 0.45)]), body)
	draw_circle(c + Vector2(0, r * 0.05), r * 0.74, body)
	_draw_oval(c + Vector2(0, r * 0.28), Vector2(r * 0.42, r * 0.38), belly)
	draw_circle(c + Vector2(-r * 0.27, -r * 0.10), r * 0.24, Color.WHITE)
	draw_circle(c + Vector2(r * 0.27, -r * 0.10), r * 0.24, Color.WHITE)
	draw_circle(c + Vector2(-r * 0.27, -r * 0.08), r * 0.11, Color("#2E2738"))
	draw_circle(c + Vector2(r * 0.27, -r * 0.08), r * 0.11, Color("#2E2738"))
	draw_colored_polygon(PackedVector2Array([c + Vector2(-r * 0.10, r * 0.12), c + Vector2(r * 0.10, r * 0.12), c + Vector2(0, r * 0.30)]), Color("#F0B35A"))

func _fox(c: Vector2, r: float) -> void:
	var orange := Color("#E8874A")
	var cream := Color("#FFF0DA")
	var ear_l := PackedVector2Array([c + Vector2(-r * 0.78, -r * 0.38), c + Vector2(-r * 0.66, -r * 1.02), c + Vector2(-r * 0.16, -r * 0.62)])
	var ear_r := PackedVector2Array([c + Vector2(r * 0.78, -r * 0.38), c + Vector2(r * 0.66, -r * 1.02), c + Vector2(r * 0.16, -r * 0.62)])
	draw_colored_polygon(ear_l, orange); draw_colored_polygon(ear_r, orange)
	draw_circle(c, r * 0.78, orange)
	draw_colored_polygon(PackedVector2Array([c + Vector2(-r * 0.55, r * 0.05), c + Vector2(0, r * 0.62), c + Vector2(r * 0.55, r * 0.05), c + Vector2(r * 0.20, r * 0.30), c + Vector2(0, r * 0.22), c + Vector2(-r * 0.20, r * 0.30)]), cream)
	_eye(c, r, 0.28, -0.10)
	draw_circle(c + Vector2(0, r * 0.20), r * 0.10, Color("#3A2A22"))

func _panda(c: Vector2, r: float) -> void:
	var black := Color("#33302E")
	draw_circle(c + Vector2(-r * 0.62, -r * 0.55), r * 0.26, black)
	draw_circle(c + Vector2(r * 0.62, -r * 0.55), r * 0.26, black)
	draw_circle(c, r * 0.78, Color("#FAF8F2"))
	_draw_oval(c + Vector2(-r * 0.28, -r * 0.08), Vector2(r * 0.20, r * 0.26), black)
	_draw_oval(c + Vector2(r * 0.28, -r * 0.08), Vector2(r * 0.20, r * 0.26), black)
	draw_circle(c + Vector2(-r * 0.28, -r * 0.06), r * 0.08, Color.WHITE)
	draw_circle(c + Vector2(r * 0.28, -r * 0.06), r * 0.08, Color.WHITE)
	draw_circle(c + Vector2(-r * 0.28, -r * 0.05), r * 0.045, black)
	draw_circle(c + Vector2(r * 0.28, -r * 0.05), r * 0.045, black)
	_draw_oval(c + Vector2(0, r * 0.22), Vector2(r * 0.12, r * 0.09), black)
	draw_arc(c + Vector2(0, r * 0.25), r * 0.16, 0.15 * PI, 0.85 * PI, 12, black, r * 0.04, true)

func _draw_oval(center: Vector2, radii: Vector2, color: Color) -> void:
	var pts := PackedVector2Array()
	for i in range(32):
		var a: float = TAU * float(i) / 32.0
		pts.append(center + Vector2(cos(a) * radii.x, sin(a) * radii.y))
	draw_colored_polygon(pts, color)
