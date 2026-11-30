extends Control
## Tela de fim de fase: pausa o jogo, mostra o resultado e oferece o próximo passo.

## Tempo antes de mostrar os botões, para não pular a tela sem querer.
@export var input_delay: float = 0.8

var _wait: float = 0.0
var _buttons: HBoxContainer
var _again: Button

@onready var _text: Label = $Panel/Text


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	# O texto deixa espaço para os botões embaixo.
	_text.offset_bottom = -24.0
	_make_buttons()
	_connect_stats.call_deferred()


func _make_buttons() -> void:
	_buttons = HBoxContainer.new()
	_buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	_buttons.add_theme_constant_override("separation", 8)
	_buttons.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_buttons.offset_top = -23.0
	_buttons.offset_bottom = -5.0
	_again = MenuWidgets.button("Jogar de novo",
			func() -> void: GameState.restart(get_tree()))
	_buttons.add_child(_again)
	_buttons.add_child(MenuWidgets.button("Seleção de fases",
			func() -> void: GameState.back_to_stage_select(get_tree())))
	add_child(_buttons)


func _connect_stats() -> void:
	var stats := get_tree().get_first_node_in_group("level_stats") as LevelStats
	if stats:
		stats.finished.connect(show_results)


func show_results(summary: Dictionary) -> void:
	var seconds := floori(summary.time)
	_text.text = "\n".join([
		"FASE CONCLUÍDA",
		"Tempo  %d:%02d" % [floori(seconds / 60.0), seconds % 60],
		"Inimigos  %d / %d" % [summary.kills, summary.total_enemies],
		"Mortes  %d" % summary.deaths,
		"",
		"Combate  %d" % summary.base,
		"Bônus de tempo  %d" % summary.time_bonus,
		"Bônus sem morrer  %d" % summary.death_bonus,
		"TOTAL  %d" % summary.score,
		"Novo recorde!" if summary.get("record", false) else "",
	])
	visible = true
	_buttons.visible = false
	_wait = input_delay
	Engine.time_scale = 1.0
	get_tree().paused = true


func _process(delta: float) -> void:
	if not visible:
		return
	# O golpe que encerrou a fase pode ter deixado o jogo em pausa de acerto.
	Engine.time_scale = 1.0
	if _buttons.visible:
		return
	_wait -= delta
	if _wait <= 0.0:
		_buttons.visible = true
		_again.grab_focus()
