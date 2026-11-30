@tool
class_name Gate
extends StaticBody2D
## Portão: parede que abre e fecha. Aberto, não colide e aparece só como marca no chão.

@export var size: Vector2 = Vector2(16.0, 64.0):
	set(value):
		size = value
		_apply_size()
@export var closed: bool = true:
	set(value):
		closed = value
		_apply_closed()
@export var closed_color: Color = Color(1.0, 0.55, 0.35)
@export var open_color: Color = Color(1.0, 0.55, 0.35, 0.18)


func _ready() -> void:
	_apply_size()
	_apply_closed()


func _apply_size() -> void:
	if not is_node_ready():
		return
	var shape := RectangleShape2D.new()
	shape.size = size
	($CollisionShape2D as CollisionShape2D).shape = shape
	queue_redraw()


func _apply_closed() -> void:
	if not is_node_ready():
		return
	($CollisionShape2D as CollisionShape2D).set_deferred("disabled", not closed)
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(-size / 2.0, size), closed_color if closed else open_color)
