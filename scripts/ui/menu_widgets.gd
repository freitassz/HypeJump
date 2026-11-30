class_name MenuWidgets
extends RefCounted
## Peças simples usadas pelos menus (resolução base 320x180).


static func label(text: String, size: int = 9, color: Color = Color.WHITE) -> Label:
	var node := Label.new()
	node.text = text
	node.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	node.add_theme_font_size_override("font_size", size)
	node.add_theme_color_override("font_color", color)
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return node


static func button(text: String, on_pressed: Callable, min_size: Vector2 = Vector2(110, 18)) -> Button:
	var node := Button.new()
	node.text = text
	node.custom_minimum_size = min_size
	node.add_theme_font_size_override("font_size", 9)
	node.pressed.connect(on_pressed)
	# Mexer o mouse sobre o botão move o foco, para teclado, controle e mouse não divergirem.
	# Só no movimento: um cursor parado não rouba o foco quando o menu abre.
	node.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseMotion and not node.has_focus():
			node.grab_focus())
	return node


## Coluna centralizada que ocupa o pai inteiro.
static func column(parent: Control, separation: int = 5) -> VBoxContainer:
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(center)
	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", separation)
	center.add_child(box)
	return box
