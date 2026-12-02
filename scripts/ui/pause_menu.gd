extends Control
## Pausa da fase: Esc no teclado, Start no controle.

var _resume: Button
var _pixel: Button


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	var shade := ColorRect.new()
	shade.color = Color(0.04, 0.05, 0.12, 0.75)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var box := MenuWidgets.column(self)
	box.add_child(MenuWidgets.label("PAUSA", 16))
	_resume = MenuWidgets.button("Continuar", close)
	box.add_child(_resume)
	box.add_child(MenuWidgets.button("Reiniciar fase",
			func() -> void: GameState.restart(get_tree())))
	box.add_child(MenuWidgets.button("Menu principal" if GameState.in_story else "Seleção de fases",
			func() -> void: GameState.back_to_stage_select(get_tree())))
	_pixel = MenuWidgets.button("", _next_pixel_size)
	box.add_child(_pixel)


func _input(event: InputEvent) -> void:
	if not _is_pause_press(event):
		return
	if visible:
		close()
	elif not get_tree().paused:
		# Se o jogo já está pausado, é a tela de resultado: não abre por cima.
		open()
	get_viewport().set_input_as_handled()


## Percorre os tamanhos de pixel, para testar sem sair da fase.
func _next_pixel_size() -> void:
	var filter := get_tree().get_first_node_in_group("pixel_filter") as PixelFilter
	if filter:
		filter.step(1, true)
		_update_pixel_text()


func _update_pixel_text() -> void:
	var filter := get_tree().get_first_node_in_group("pixel_filter") as PixelFilter
	_pixel.visible = filter != null
	if filter:
		_pixel.text = PixelFilter.describe(filter.pixel_size)


func open() -> void:
	visible = true
	_update_pixel_text()
	get_tree().paused = true
	_resume.grab_focus()


func close() -> void:
	visible = false
	get_tree().paused = false


func _process(_delta: float) -> void:
	# Uma pausa de acerto em andamento não pode deixar o menu lento.
	if visible:
		Engine.time_scale = 1.0


func _is_pause_press(event: InputEvent) -> bool:
	var key := event as InputEventKey
	if key:
		return key.pressed and not key.echo and key.physical_keycode == KEY_ESCAPE
	var button := event as InputEventJoypadButton
	return button != null and button.pressed and button.button_index == JOY_BUTTON_START
