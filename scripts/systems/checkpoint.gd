@tool
class_name Checkpoint
extends Node2D
## Ao passar por ele, vira o ponto de retorno quando a vida zera. Só um fica aceso.
## Cair num buraco continua voltando ao último chão seguro.

signal activated

@export var size: Vector2 = Vector2(24.0, 24.0):
	set(value):
		size = value
		queue_redraw()
@export var off_color: Color = Color(0.45, 0.48, 0.6):
	set(value):
		off_color = value
		queue_redraw()
@export var on_color: Color = Color(0.45, 1.0, 0.65)
@export var burst_amount: int = 18
@export var burst_speed: float = 80.0

var active: bool = false


func _ready() -> void:
	add_to_group("checkpoints")


func _physics_process(_delta: float) -> void:
	if Engine.is_editor_hint() or active:
		return
	var player := get_tree().get_first_node_in_group("player") as Player
	if player == null or player.state == Player.State.FALL:
		return
	if Rect2(-size / 2.0, size).has_point(to_local(player.global_position)):
		activate(player)


func activate(player: Player) -> void:
	for node in get_tree().get_nodes_in_group("checkpoints"):
		(node as Checkpoint).deactivate()
	active = true
	player.set_checkpoint(global_position)
	Effects.burst(get_parent(), global_position, on_color, burst_amount, burst_speed)
	queue_redraw()
	activated.emit()


func deactivate() -> void:
	active = false
	queue_redraw()


func _draw() -> void:
	var color := on_color if active else off_color
	var half := size / 2.0
	var ring := PackedVector2Array([
		Vector2(0, -half.y), Vector2(half.x, 0), Vector2(0, half.y), Vector2(-half.x, 0),
		Vector2(0, -half.y)])
	draw_colored_polygon(ring.slice(0, 4), Color(color, 0.25 if active else 0.12))
	draw_polyline(ring, color, 1.0)
	draw_rect(Rect2(-2.0, -2.0, 4.0, 4.0), color)
