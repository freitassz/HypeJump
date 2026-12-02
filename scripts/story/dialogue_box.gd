class_name DialogueBox
extends CanvasLayer
## Caixa de diálogo na parte de baixo da tela. Pausa o jogo enquanto está aberta.
## Pulo, ataque ou Enter: completa a fala ou passa para a próxima. Esc pula tudo.
## Uso: `DialogueBox.play(self, "id")` e, se precisar, `await caixa.finished`.

signal finished

## Letras por segundo.
@export var type_speed: float = 45.0
@export var box_color: Color = Color(0.05, 0.02, 0.03, 0.92)
@export var border_color: Color = Color("ff8a3a")
@export var text_color: Color = Color("f6e6d8")

var _lines: Array = []
var _index: int = -1
var _shown: float = 0.0
var _name: Label
var _text: Label
var _hint: Label
## O jogo já estava pausado antes (ex.: cutscene que roda pausada).
var _was_paused: bool = false


## Cria a caixa, mostra o diálogo e se apaga no fim. Devolve a caixa (para `await finished`).
static func play(owner_node: Node, id: String) -> DialogueBox:
	var box := DialogueBox.new()
	owner_node.get_tree().root.add_child(box)
	box.start(StoryText.get_lines(id))
	return box


func _ready() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	var panel := Panel.new()
	var style := StyleBoxFlat.new()
	style.bg_color = box_color
	style.border_color = border_color
	style.set_border_width_all(1)
	panel.add_theme_stylebox_override("panel", style)
	panel.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	panel.offset_left = 8.0
	panel.offset_right = -8.0
	panel.offset_top = -52.0
	panel.offset_bottom = -6.0
	add_child(panel)
	_name = Label.new()
	_name.position = Vector2(6, 2)
	_name.add_theme_font_size_override("font_size", 8)
	panel.add_child(_name)
	_text = Label.new()
	_text.position = Vector2(6, 13)
	_text.size = Vector2(292, 30)
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.add_theme_font_size_override("font_size", 8)
	_text.add_theme_color_override("font_color", text_color)
	_text.add_theme_constant_override("line_spacing", -1)
	panel.add_child(_text)
	_hint = Label.new()
	_hint.text = "▼"
	_hint.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_hint.position = Vector2(-12, -12)
	_hint.add_theme_font_size_override("font_size", 7)
	_hint.add_theme_color_override("font_color", border_color)
	panel.add_child(_hint)


func start(lines: Array) -> void:
	_lines = lines
	_was_paused = get_tree().paused
	get_tree().paused = true
	Engine.time_scale = 1.0
	_index = -1
	_next()


func _process(delta: float) -> void:
	if _index < 0 or _index >= _lines.size():
		return
	_shown += delta * type_speed
	_text.visible_characters = int(_shown)
	_hint.visible = _line_done() and fmod(Time.get_ticks_msec() / 1000.0, 0.6) < 0.4


func _input(event: InputEvent) -> void:
	if _index < 0:
		return
	var key := event as InputEventKey
	if key and key.pressed and not key.echo and key.physical_keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		_close()
		return
	if event.is_echo() or not (event.is_action_pressed("jump") or event.is_action_pressed("attack")
			or event.is_action_pressed("ui_accept")):
		return
	get_viewport().set_input_as_handled()
	if _line_done():
		_next()
	else:
		_shown = _text.text.length()


func _line_done() -> bool:
	return _text.visible_characters < 0 or _text.visible_characters >= _text.text.length()


func _next() -> void:
	_index += 1
	if _index >= _lines.size():
		_close()
		return
	var line: Array = _lines[_index]
	var speaker: String = line[0]
	_name.text = speaker
	_name.visible = not speaker.is_empty()
	_name.add_theme_color_override("font_color", StoryText.SPEAKER_COLORS.get(speaker, Color.WHITE))
	_text.text = line[1]
	_shown = 0.0
	_text.visible_characters = 0


func _close() -> void:
	_index = _lines.size()
	visible = false
	# Um instante antes de soltar o jogo: o botão que fechou não vira pulo ou golpe.
	await get_tree().create_timer(0.1, true, false, true).timeout
	if not _was_paused:
		get_tree().paused = false
	finished.emit()
	queue_free()
