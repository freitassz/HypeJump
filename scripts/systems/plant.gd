class_name Plant
extends Node2D
## Mato quebrável (estilo Zelda). Não bloqueia ninguém: some ao ser cortado por
## qualquer ataque do player e solta folhinhas. Fica no grupo `breakables`.

signal broken(at: Vector2)

## Alcance do mato para os ataques (somado ao do golpe).
@export var radius: float = 7.0
@export var color: Color = Color("4a6a3a"):
	set(value):
		color = value
		queue_redraw()
@export var tip_color: Color = Color("7a9a4a"):
	set(value):
		tip_color = value
		queue_redraw()
@export var burst_amount: int = 7

var _blades: Array[Vector3] = []
var _broken: bool = false


func _ready() -> void:
	add_to_group("breakables")
	# Cada mato tem um formato próprio, mas sempre o mesmo (a posição vira a semente).
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(position)
	for i in rng.randi_range(5, 7):
		# x, altura e inclinação de cada folha.
		_blades.append(Vector3(rng.randf_range(-5.0, 5.0), rng.randf_range(5.0, 9.0), rng.randf_range(-2.0, 2.0)))
	queue_redraw()


func is_broken() -> bool:
	return _broken


## Corta o mato. `direction` espalha as folhas para longe do golpe.
func smash(direction: Vector2 = Vector2.ZERO) -> void:
	if _broken:
		return
	_broken = true
	remove_from_group("breakables")
	Effects.burst(get_parent(), global_position + Vector2(0.0, -3.0), tip_color, burst_amount, 70.0,
			direction, 70.0, 0.35, 1.8)
	Effects.burst(get_parent(), global_position, color, 4, 45.0, Vector2.ZERO, 180.0, 0.3, 1.5)
	broken.emit(global_position)
	queue_free()


func _draw() -> void:
	for blade in _blades:
		var base := Vector2(blade.x, 0.0)
		var tip := Vector2(blade.x + blade.z, -blade.y)
		draw_polygon(PackedVector2Array([base + Vector2(-1.5, 0.0), tip, base + Vector2(1.5, 0.0)]), [color])
		draw_circle(tip, 0.9, tip_color)
	# Base mais escura, para o tufo parecer preso ao chão.
	draw_rect(Rect2(-5.0, -1.0, 10.0, 2.0), color.darkened(0.35))
