extends Control
## Tela de fim de fase: pausa o jogo, mostra o resultado e a nota, e oferece o próximo passo.

## Tempo antes de mostrar os botões, para não pular a tela sem querer.
@export var input_delay: float = 0.8
## Cores das notas S, A, B e C.
@export var s_color: Color = Color(1.0, 0.9, 0.35)
@export var a_color: Color = Color(0.45, 1.0, 0.65)
@export var b_color: Color = Color(0.45, 0.8, 1.0)
@export var c_color: Color = Color(0.75, 0.75, 0.85)

var _wait: float = 0.0
var _buttons: HBoxContainer
var _again: Button
var _letter: Label
var _parts: Label
var _tip: Label

@onready var _text: Label = $Panel/Text


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_layout()
	_make_buttons()
	_connect_stats.call_deferred()


## Números à esquerda, nota à direita, dica e botões embaixo.
func _layout() -> void:
	var title := MenuWidgets.label("CÍRCULO CONCLUÍDO", 12)
	_place(title, 0.0, 4.0, 320.0, 20.0)
	_text.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_text.position = Vector2(10, 24)
	_text.size = Vector2(150, 118)
	_text.add_theme_font_size_override("font_size", 8)
	_letter = MenuWidgets.label("", 44)
	_place(_letter, 170.0, 14.0, 130.0, 62.0)
	_parts = MenuWidgets.label("", 8)
	_place(_parts, 170.0, 76.0, 130.0, 66.0)
	_tip = MenuWidgets.label("", 8, Color(0.75, 0.8, 1.0))
	_place(_tip, 0.0, 143.0, 320.0, 12.0)


func _place(node: Label, x: float, y: float, width: float, height: float) -> void:
	$Panel.add_child(node)
	node.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	node.position = Vector2(x, y)
	node.size = Vector2(width, height)


func _make_buttons() -> void:
	_buttons = HBoxContainer.new()
	_buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	_buttons.add_theme_constant_override("separation", 8)
	_buttons.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_buttons.offset_top = -23.0
	_buttons.offset_bottom = -5.0
	if GameState.in_story:
		# Na história, o botão principal segue para o próximo círculo.
		_again = MenuWidgets.button("Continuar",
				func() -> void: GameState.advance(get_tree()), Vector2(90, 18))
		_buttons.add_child(_again)
		_buttons.add_child(MenuWidgets.button("Jogar de novo",
				func() -> void: GameState.restart(get_tree()), Vector2(90, 18)))
	else:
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
		"Tempo  %d:%02d" % [floori(seconds / 60.0), seconds % 60],
		"Inimigos  %d / %d" % [summary.kills, summary.total_enemies],
		"Mortes  %d" % summary.deaths,
		"Golpes levados  %d" % summary.hits,
		"",
		"Combate  %d" % summary.base,
		"Bônus de tempo  %d" % summary.time_bonus,
		"Bônus sem morrer  %d" % summary.death_bonus,
		"TOTAL  %d" % summary.score,
		"Novo recorde!" if summary.record else "",
	])
	_letter.text = summary.grade
	_letter.add_theme_color_override("font_color",
			{"S": s_color, "A": a_color, "B": b_color, "C": c_color}[summary.grade])
	var lines: Array[String] = []
	var weakest: Dictionary = {}
	for part: Dictionary in summary.parts:
		lines.append("%s  %d/%d" % [part.title, part.got, part.max])
		if weakest.is_empty() or part.max - part.got > weakest.max - weakest.got:
			weakest = part
	_parts.text = "\n".join(lines)
	_tip.text = _make_tip(summary, weakest)
	visible = true
	_buttons.visible = false
	_wait = input_delay
	Engine.time_scale = 1.0
	get_tree().paused = true


## Aponta onde há mais a ganhar.
func _make_tip(summary: Dictionary, weakest: Dictionary) -> String:
	if summary.grade == "S":
		return "Perfeito!"
	if weakest.max == weakest.got:
		return ""
	return "Para melhorar: %s" % weakest.tip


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
