extends Label
## Contador de pontos da fase, com um pulinho ao ganhar.

@export var pop_color: Color = Color(1.0, 0.9, 0.35)
@export var pop_time: float = 0.25


func _ready() -> void:
	# A fase pode ficar depois do HUD na árvore.
	_connect_stats.call_deferred()


func _connect_stats() -> void:
	var stats := get_tree().get_first_node_in_group("level_stats") as LevelStats
	if stats == null:
		visible = false
		return
	text = str(stats.score)
	stats.score_changed.connect(_on_score_changed)


func _on_score_changed(score: int) -> void:
	text = str(score)
	modulate = pop_color
	create_tween().tween_property(self, "modulate", Color.WHITE, pop_time)
