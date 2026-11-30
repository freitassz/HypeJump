extends Label
## Mostra velocidade e estado do player para ajudar a ajustar os números.

@export var player: Player
## Começa visível; F3 liga e desliga (tecla fixa, só para depuração).
@export var start_visible: bool = true


func _ready() -> void:
	visible = start_visible


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key and key.pressed and not key.echo and key.physical_keycode == KEY_F3:
		visible = not visible


func _process(_delta: float) -> void:
	if player == null:
		return
	text = "vida %d  vel %d  %s  dash aereo %s  pulo extra %d" % [
		player.health,
		roundi(player.velocity.length()),
		Player.State.keys()[player.state],
		"ok" if player.can_air_dash else "--",
		player.air_jumps_left,
	]
