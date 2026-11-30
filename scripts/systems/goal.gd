@tool
class_name Goal
extends Node2D
## Linha de chegada: encostar encerra a fase.

@export var size: Vector2 = Vector2(32.0, 96.0):
	set(value):
		size = value
		queue_redraw()
@export var color: Color = Color(1.0, 0.9, 0.35)


func _physics_process(_delta: float) -> void:
	if Engine.is_editor_hint():
		return
	var stats := get_tree().get_first_node_in_group("level_stats") as LevelStats
	var player := get_tree().get_first_node_in_group("player") as Player
	if stats == null or player == null or stats.done or player.state == Player.State.FALL:
		return
	if Rect2(-size / 2.0, size).has_point(to_local(player.global_position)):
		stats.finish()


func _draw() -> void:
	# Quadriculado de chegada.
	var cell := 8.0
	var area := Rect2(-size / 2.0, size)
	for x in ceili(size.x / cell):
		for y in ceili(size.y / cell):
			var rect := Rect2(area.position + Vector2(x, y) * cell, Vector2(cell, cell))
			draw_rect(rect.intersection(area), Color(color, 0.85 if (x + y) % 2 == 0 else 0.25))
