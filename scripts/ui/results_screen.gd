extends Control
## Tela de fim de fase: pausa o jogo, mostra o resultado e deixa jogar de novo.

## Tempo antes de aceitar o botão, para não pular a tela sem querer.
@export var input_delay: float = 0.8

var _wait: float = 0.0

@onready var _text: Label = $Panel/Text


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_connect_stats.call_deferred()


func _connect_stats() -> void:
	var stats := get_tree().get_first_node_in_group("level_stats") as LevelStats
	if stats:
		stats.finished.connect(show_results)


func show_results(summary: Dictionary) -> void:
	var seconds := floori(summary.time)
	_text.text = "\n".join([
		"FASE CONCLUÍDA",
		"",
		"Tempo  %d:%02d" % [seconds / 60, seconds % 60],
		"Inimigos  %d / %d" % [summary.kills, summary.total_enemies],
		"Mortes  %d" % summary.deaths,
		"",
		"Combate  %d" % summary.base,
		"Bônus de tempo  %d" % summary.time_bonus,
		"Bônus sem morrer  %d" % summary.death_bonus,
		"TOTAL  %d" % summary.score,
		"",
		"Pulo ou Katana: jogar de novo",
	])
	visible = true
	_wait = input_delay
	Engine.time_scale = 1.0
	get_tree().paused = true


func _process(delta: float) -> void:
	if not visible:
		return
	# O golpe que encerrou a fase pode ter deixado o jogo em pausa de acerto.
	Engine.time_scale = 1.0
	_wait -= delta
	if _wait > 0.0:
		return
	for action: StringName in [&"jump", &"attack", &"ui_accept"]:
		if Input.is_action_just_pressed(action):
			get_tree().paused = false
			get_tree().reload_current_scene()
			return
