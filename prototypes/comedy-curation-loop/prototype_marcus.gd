# PROTOTYPE - NOT FOR PRODUCTION
# Question: Does the comedy-curation loop feel satisfying and funny?
# Date: 2026-04-21
#
# Marcus V. — procedural sketch avatar, 175×230px canvas.
# Drawn entirely with Godot draw_* primitives. No image assets.

extends Node2D

# Palette
const C_SKIN        := Color(0.82, 0.67, 0.50)
const C_SKIN_SHADOW := Color(0.62, 0.47, 0.34)
const C_HAIR        := Color(0.18, 0.12, 0.07)
const C_SHIRT       := Color(0.70, 0.36, 0.12)   # burnt orange (ARTIST.color)
const C_JEANS       := Color(0.26, 0.33, 0.46)
const C_DARK        := Color(0.10, 0.07, 0.05)
const C_WHITE_EYE   := Color(0.94, 0.90, 0.84)
const C_PAINT_BLUE  := Color(0.30, 0.52, 0.78)
const C_PAINT_YEL   := Color(0.86, 0.70, 0.14)
const C_PAINT_RED   := Color(0.80, 0.24, 0.16)
const C_CUP         := Color(0.58, 0.38, 0.20)
const C_CUP_RIM     := Color(0.78, 0.58, 0.36)
const C_SHOE        := Color(0.16, 0.12, 0.10)


func _draw() -> void:
	_draw_legs()
	_draw_torso()
	_draw_arms()
	_draw_neck()
	_draw_head()
	_draw_face()
	_draw_hair()
	_draw_shoes()
	_draw_sketch_lines()


func _draw_legs() -> void:
	# Left leg
	draw_rect(Rect2(42, 158, 36, 60), C_JEANS)
	# Right leg
	draw_rect(Rect2(96, 158, 36, 60), C_JEANS)
	# Jeans crease lines
	draw_line(Vector2(60, 175), Vector2(58, 210), Color(C_DARK, 0.25), 1.2)
	draw_line(Vector2(113, 175), Vector2(111, 210), Color(C_DARK, 0.25), 1.2)


func _draw_torso() -> void:
	# Main torso shape — slightly wider at shoulders
	var points := PackedVector2Array([
		Vector2(28, 98), Vector2(147, 98),
		Vector2(140, 162), Vector2(35, 162)
	])
	draw_colored_polygon(points, C_SHIRT)

	# Paint splatters — signature Marcus detail
	_splat(Vector2(52, 115), 9.0, C_PAINT_BLUE)
	_splat(Vector2(108, 133), 7.0, C_PAINT_YEL)
	_splat(Vector2(76, 152), 5.5, C_PAINT_RED)
	_splat(Vector2(122, 108), 6.0, C_PAINT_BLUE)
	_splat(Vector2(90, 118), 4.0, C_PAINT_YEL)


func _draw_arms() -> void:
	# Left arm — hanging at side, slightly bent
	var left_arm := PackedVector2Array([
		Vector2(8, 98), Vector2(34, 98),
		Vector2(30, 160), Vector2(6, 155)
	])
	draw_colored_polygon(left_arm, C_SHIRT)
	# Left hand
	draw_circle(Vector2(18, 164), 11, C_SKIN)
	draw_circle(Vector2(10, 162), 7, C_SKIN)   # thumb
	# Small paint smear on left hand
	_splat(Vector2(20, 168), 4.0, C_PAINT_BLUE)

	# Right arm — raised slightly, holding coffee
	var right_arm := PackedVector2Array([
		Vector2(141, 98), Vector2(167, 98),
		Vector2(172, 148), Vector2(146, 153)
	])
	draw_colored_polygon(right_arm, C_SHIRT)

	# Coffee cup in right hand
	draw_rect(Rect2(162, 140, 20, 26), C_CUP)
	draw_rect(Rect2(162, 138, 20, 6), C_CUP_RIM)
	# Cup handle
	draw_arc(Vector2(182, 153), 9, -1.1, 1.1, 10, C_CUP, 3.0)
	# Steam wisps
	draw_line(Vector2(167, 137), Vector2(165, 128), Color(C_WHITE_EYE, 0.5), 1.5)
	draw_line(Vector2(173, 136), Vector2(175, 126), Color(C_WHITE_EYE, 0.5), 1.5)
	draw_line(Vector2(179, 137), Vector2(177, 128), Color(C_WHITE_EYE, 0.5), 1.5)


func _draw_neck() -> void:
	draw_rect(Rect2(72, 80, 30, 22), C_SKIN)


func _draw_head() -> void:
	# Head — slightly wide, not perfectly round
	draw_circle(Vector2(88, 57), 40, C_SKIN)
	# Slight jaw definition
	draw_circle(Vector2(72, 70), 18, C_SKIN)
	draw_circle(Vector2(104, 70), 18, C_SKIN)
	draw_rect(Rect2(72, 70, 32, 15), C_SKIN)


func _draw_face() -> void:
	# Eyes — slightly skeptical, one marginally narrower
	draw_circle(Vector2(75, 57), 8, C_WHITE_EYE)
	draw_circle(Vector2(101, 57), 8, C_WHITE_EYE)
	draw_circle(Vector2(76, 58), 5, C_DARK)          # left iris/pupil
	draw_circle(Vector2(102, 58), 5, C_DARK)         # right iris/pupil
	draw_circle(Vector2(78, 56), 1.8, C_WHITE_EYE)   # left shine
	draw_circle(Vector2(104, 56), 1.8, C_WHITE_EYE)  # right shine

	# Eyebrows — left slightly raised (quizzical), right lower (skeptical)
	draw_line(Vector2(65, 47), Vector2(83, 50), C_HAIR, 2.8)
	draw_line(Vector2(93, 50), Vector2(111, 48), C_HAIR, 2.8)

	# Nose — minimal, just the shadow suggestion
	draw_line(Vector2(89, 63), Vector2(87, 72), C_SKIN_SHADOW, 1.8)
	draw_arc(Vector2(89, 73), 5, 0.2, PI - 0.2, 8, C_SKIN_SHADOW, 1.5)

	# Mouth — slight smirk, not quite convinced by whatever you just said
	draw_line(Vector2(76, 82), Vector2(94, 80), C_DARK, 2.2)
	draw_line(Vector2(94, 80), Vector2(99, 83), C_DARK, 1.8)

	# Stubble — a ring of small dots at jaw line
	var stubble_pts := [
		Vector2(68, 74), Vector2(73, 78), Vector2(80, 82),
		Vector2(95, 82), Vector2(102, 79), Vector2(107, 75),
		Vector2(70, 70), Vector2(106, 70),
	]
	for p: Vector2 in stubble_pts:
		draw_circle(p, 1.4, Color(C_SKIN_SHADOW, 0.7))


func _draw_hair() -> void:
	# Main hair mass — scruffy, occupies real estate above head
	draw_circle(Vector2(88, 28), 32, C_HAIR)
	draw_circle(Vector2(62, 40), 20, C_HAIR)
	draw_circle(Vector2(114, 40), 20, C_HAIR)
	draw_circle(Vector2(74, 18), 16, C_HAIR)
	draw_circle(Vector2(104, 16), 15, C_HAIR)
	# A strand or two sticking up — it's been a long night
	draw_circle(Vector2(92, 8), 9, C_HAIR)
	draw_circle(Vector2(80, 12), 7, C_HAIR)
	draw_circle(Vector2(106, 10), 6, C_HAIR)
	# Sideburns
	draw_rect(Rect2(47, 55, 12, 28), C_HAIR)
	draw_rect(Rect2(118, 55, 12, 28), C_HAIR)


func _draw_shoes() -> void:
	# Left shoe — slightly worn, not quite the same as right
	var left_shoe := PackedVector2Array([
		Vector2(35, 218), Vector2(82, 218),
		Vector2(84, 230), Vector2(32, 230)
	])
	draw_colored_polygon(left_shoe, C_SHOE)
	# Right shoe
	var right_shoe := PackedVector2Array([
		Vector2(92, 218), Vector2(138, 218),
		Vector2(140, 230), Vector2(90, 230)
	])
	draw_colored_polygon(right_shoe, C_SHOE)


func _draw_sketch_lines() -> void:
	# Loose outline pass — imprecise lines that read as hand-drawn
	var c := Color(C_DARK, 0.55)
	var w := 1.4

	# Head outline (not a perfect circle)
	draw_arc(Vector2(88, 57), 40, 0.3, TAU - 0.1, 32, c, w)

	# Torso sides
	draw_line(Vector2(30, 100), Vector2(36, 160), c, w)
	draw_line(Vector2(145, 100), Vector2(139, 160), c, w)
	draw_line(Vector2(36, 160), Vector2(139, 160), c, w)  # waist

	# Arm outlines
	draw_line(Vector2(8, 100), Vector2(6, 158), c, w)
	draw_line(Vector2(165, 100), Vector2(170, 150), c, w)

	# Leg separation
	draw_line(Vector2(78, 162), Vector2(78, 220), c, w)

	# Shoe outlines
	draw_line(Vector2(33, 218), Vector2(84, 218), c, w)
	draw_line(Vector2(90, 218), Vector2(140, 218), c, w)


func _splat(center: Vector2, radius: float, col: Color) -> void:
	draw_circle(center, radius, col)
	draw_circle(center + Vector2(radius * 0.9, radius * 0.4), radius * 0.55, col)
	draw_circle(center + Vector2(-radius * 0.7, radius * 0.8), radius * 0.45, col)
	draw_circle(center + Vector2(radius * 0.3, -radius * 0.9), radius * 0.38, col)
	draw_circle(center + Vector2(-radius * 1.1, -radius * 0.3), radius * 0.3, col)
