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


## Face da frente, na borda de baixo, para a parede ter volume (transparente = sem).
@export var face_color: Color = Color(0, 0, 0, 0):
	set(value):
		face_color = value
		queue_redraw()
@export var face_height: float = 6.0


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
	if face_color.a > 0.0:
		var height := minf(face_height, size.y)
		draw_rect(Rect2(-size.x / 2.0, size.y / 2.0 - height, size.x, height), face_color)
