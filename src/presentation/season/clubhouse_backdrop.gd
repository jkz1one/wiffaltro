class_name ClubhouseBackdrop
extends Control


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)


func _draw() -> void:
	# The mark is just the infield diamond, inner arc and outer field outline.
	var origin: Vector2 = Vector2(size.x * 0.84, size.y * 0.91)
	var color: Color = Color("233b32")
	var scale_factor: float = minf(1.0, maxf(0.45, size.y / 560.0))
	var inner_radius: float = 110.0 * scale_factor
	var outer_radius: float = 220.0 * scale_factor
	var left: float = PI * 1.12
	var right: float = PI * 1.88
	draw_arc(origin, inner_radius, left, right, 64, color, 1.5, true)
	draw_arc(origin, outer_radius, left, right, 64, color, 1.5, true)
	for angle: float in [left, right]:
		draw_line(origin, origin + Vector2.from_angle(angle) * outer_radius, color, 1.5, true)
	var diamond: PackedVector2Array = PackedVector2Array([
		origin, origin + Vector2(-74, -74) * scale_factor,
		origin + Vector2(0, -148) * scale_factor,
		origin + Vector2(74, -74) * scale_factor, origin])
	draw_polyline(diamond, color, 1.5, true)
