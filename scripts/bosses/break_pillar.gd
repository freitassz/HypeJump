@tool
class_name BreakPillar
extends StaticBody2D
## Pilar que quebra quando o boss bate nele. `restore` levanta de novo.

@export var size: Vector2 = Vector2(24.0, 24.0):
	set(value):
		size = value
		_apply_size()
@export var color: Color = Color(0.82, 0.74, 0.66)
@export var crack_color: Color = Color(0.35, 0.25, 0.22)
@export var rubble_color: Color = Color(0.82, 0.74, 0.66, 0.25)

var broken: bool = false


func _ready() -> void:
	add_to_group("break_pillars")
	_apply_size()


func break_apart() -> void:
	if broken:
		return
	broken = true
	($CollisionShape2D as CollisionShape2D).set_deferred("disabled", true)
	Effects.burst(get_parent(), global_position, color, 30, 130.0, Vector2.ZERO, 180.0, 0.6, 3.0)
	queue_redraw()


func restore() -> void:
	if not broken:
		return
	broken = false
	($CollisionShape2D as CollisionShape2D).set_deferred("disabled", false)
	Effects.burst(get_parent(), global_position, color, 10, 50.0)
	queue_redraw()


func _apply_size() -> void:
	if not is_node_ready():
		return
	var shape := RectangleShape2D.new()
	shape.size = size
	($CollisionShape2D as CollisionShape2D).shape = shape
	queue_redraw()


func _draw() -> void:
	var rect := Rect2(-size / 2.0, size)
	if broken:
		draw_rect(rect, rubble_color)
		return
	draw_rect(rect, color)
	# Rachaduras: avisam que dá para quebrar.
	draw_polyline(PackedVector2Array([rect.position + size * Vector2(0.3, 0.0),
			rect.position + size * Vector2(0.55, 0.4), rect.position + size * Vector2(0.4, 0.65),
			rect.position + size * Vector2(0.6, 1.0)]), crack_color, 1.0)
	draw_line(rect.position + size * Vector2(0.55, 0.4), rect.position + size * Vector2(0.9, 0.3), crack_color, 1.0)
