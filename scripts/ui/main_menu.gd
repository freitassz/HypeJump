extends Control
## Menu principal e seleção de fases. Teclado, controle e mouse.

@export var title_color: Color = Color("ff5a1f")
@export var record_color: Color = Color("ffd23a")

var _title_page: Control
var _select_page: Control
var _play_button: Button
var _stage_buttons: Array[Button] = []


func _ready() -> void:
	# Vale também para as fases abertas a partir daqui.
	RenderingServer.set_default_clear_color(GameState.BACKGROUND)
	_title_page = _make_title_page()
	_select_page = _make_select_page()
	if GameState.open_stage_select:
		GameState.open_stage_select = false
		show_stage_select()
	else:
		show_title()


func _unhandled_input(event: InputEvent) -> void:
	if _select_page.visible and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		show_title()


func show_title() -> void:
	_select_page.visible = false
	_title_page.visible = true
	_play_button.grab_focus()


func show_stage_select() -> void:
	_title_page.visible = false
	_select_page.visible = true
	_stage_buttons[GameState.last_stage].grab_focus()


func _page() -> Control:
	var page := Control.new()
	page.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(page)
	return page


func _make_title_page() -> Control:
	var page := _page()
	var box := MenuWidgets.column(page)
	box.add_child(MenuWidgets.label("HYPEJUMP", 28, title_color))
	box.add_child(MenuWidgets.label("um bombeiro contra o inferno", 8))
	box.add_child(_gap(8))
	var buttons: Array[Button] = []
	if GameState.can_continue():
		buttons.append(MenuWidgets.button("Continuar história",
				func() -> void: GameState.continue_story(get_tree())))
	buttons.append(MenuWidgets.button("Novo jogo",
			func() -> void: GameState.new_game(get_tree())))
	buttons.append(MenuWidgets.button("Escolher fase", show_stage_select))
	buttons.append(MenuWidgets.button("Sair", func() -> void: get_tree().quit()))
	for button in buttons:
		button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		box.add_child(button)
	_play_button = buttons[0]
	return page


func _make_select_page() -> Control:
	var page := _page()
	var box := MenuWidgets.column(page, 8)
	box.add_child(MenuWidgets.label("ESCOLHA A FASE", 14))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	box.add_child(row)
	for i in GameState.STAGES.size():
		row.add_child(_make_card(i))
	var back := MenuWidgets.button("Voltar", show_title, Vector2(70, 16))
	back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(back)
	return page


func _make_card(index: int) -> Control:
	var stage: Dictionary = GameState.STAGES[index]
	var card := VBoxContainer.new()
	card.add_theme_constant_override("separation", 2)
	var swatch := ColorRect.new()
	swatch.color = stage.color
	swatch.custom_minimum_size = Vector2(90, 36)
	card.add_child(swatch)
	var number := MenuWidgets.label(str(index + 1), 20)
	number.set_anchors_preset(Control.PRESET_FULL_RECT)
	number.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	swatch.add_child(number)
	var unlocked := GameState.is_stage_unlocked(index)
	var button := MenuWidgets.button(stage.name if unlocked else "Bloqueada",
			func() -> void: GameState.play_stage(get_tree(), index), Vector2(90, 18))
	button.disabled = not unlocked
	if not unlocked:
		swatch.color = Color(0.2, 0.15, 0.15)
		# Botão desativado não recebe foco; o cartão continua navegável pelos outros.
		button.focus_mode = Control.FOCUS_ALL
	_stage_buttons.append(button)
	card.add_child(button)
	card.add_child(MenuWidgets.label(stage.description if unlocked else "Avance na história", 7))
	var best := GameState.best_score(stage.scene)
	var grade := GameState.best_grade(stage.scene)
	var result := "Não concluída"
	if best >= 0:
		result = "Recorde %d" % best if grade.is_empty() else "Nota %s  %d" % [grade, best]
	card.add_child(MenuWidgets.label(result,
			7, record_color if best >= 0 else Color(0.65, 0.68, 0.8)))
	return card


func _gap(height: float) -> Control:
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, height)
	return gap
