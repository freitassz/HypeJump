@tool
extends StaticBody2D
## Parede retangular. Ajuste `size` no Inspector.

@export var size: Vector2 = Vector2(32.0, 32.0):
	set(value):
		size = value
		_apply_size()

@export var color: Color = Color(0.55, 0.6, 0.85):
	set(value):
		color = value
		queue_redraw()


func _ready() -> void:
	_apply_size()


func _apply_size() -> void:
	if not is_node_ready():
		return
	var shape := RectangleShape2D.new()
	shape.size = size
	($CollisionShape2D as CollisionShape2D).shape = shape
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(-size / 2.0, size), color)
