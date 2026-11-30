@tool
class_name Spikes
extends Node2D
## Espinhos: quem pisa leva um golpe (sem empurrão) e anda devagar enquanto estiver em cima.
## Pulo e dash passam por cima. Redimensionável pela propriedade `size`.

@export var size: Vector2 = Vector2(32.0, 32.0):
	set(value):
		size = value
		queue_redraw()
@export var damage: int = 1
## Fração da velocidade máxima enquanto pisa neles.
@export_range(0.05, 1.0) var speed_factor: float = 0.45
@export var base_color: Color = Color(0.14, 0.12, 0.22):
	set(value):
		base_color = value
		queue_redraw()
@export var spike_color: Color = Color(0.8, 0.82, 0.9):
	set(value):
		spike_color = value
		queue_redraw()


func _ready() -> void:
	add_to_group("spikes")


func contains(point: Vector2) -> bool:
	return Rect2(-size / 2.0, size).has_point(to_local(point))


func _draw() -> void:
	var rect := Rect2(-size / 2.0, size)
	draw_rect(rect, base_color)
	var columns := maxi(floori(size.x / 8.0), 1)
	var rows := maxi(floori(size.y / 8.0), 1)
	var cell := Vector2(size.x / columns, size.y / rows)
	for x in columns:
		for y in rows:
			var corner := rect.position + Vector2(x, y) * cell
			draw_colored_polygon(PackedVector2Array([
				corner + Vector2(cell.x * 0.5, 1.0),
				corner + Vector2(cell.x - 2.0, cell.y - 2.0),
				corner + Vector2(2.0, cell.y - 2.0)]), spike_color)
