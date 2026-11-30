extends Label
## Mostra velocidade e estado do player para ajudar a ajustar os números.

@export var player: Player
## Começa visível; F3 liga e desliga (tecla fixa, só para depuração).
@export var start_visible: bool = true


func _ready() -> void:
	visible = start_visible
	if player == null:
		player = get_tree().get_first_node_in_group("player") as Player


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key and key.pressed and not key.echo and key.physical_keycode == KEY_F3:
		visible = not visible


func _process(_delta: float) -> void:
	if player == null:
		return
	var hype := player.get_node_or_null("Hype") as Hype
	text = "hype %d  vel %d  %s  dash aereo %s  pulo extra %d" % [
		roundi(hype.value) if hype else 0,
		roundi(player.velocity.length()),
		Player.State.keys()[player.state],
		"ok" if player.can_air_dash else "--",
		player.air_jumps_left,
	]
